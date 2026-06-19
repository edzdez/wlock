open! Core
open Wayland

let run_exn config env =
  Eio.Switch.run (fun sw ->
    let transport = Unix_transport.connect ~sw ~net:env#net () in
    let display = Client.connect ~sw transport in
    let reg = Registry.of_display display in
    let compositor = Registry.bind reg (new Wayland_client.Wl_compositor.v4) in
    let shm =
      Registry.bind
        reg
        object
          inherit [_] Wayland_client.Wl_shm.v1
          method private on_format _ ~format:_ = ()
        end
    in
    let user = (Core_unix.Passwd.getbyuid_exn (Core_unix.getuid ())).name in
    let lock = Lock.acquire_exn reg in
    let password = Password.create () in
    let layout = ref None in
    let status = ref Auth.Status.Idle in
    let surfaces =
      List.map (Output.bind_all_exn reg) ~f:(fun output ->
        Surface.create_exn
          ~compositor
          ~shm
          ~lock:(Lock.proxy lock)
          ~output:(Output.proxy output)
          ~password
          ~layout
          ~status
          ~config)
    in
    let redraw_all () =
      List.iter surfaces ~f:(fun surface ->
        try Surface.redraw_exn surface with
        | exn -> eprint_s [%message "failed to redraw lock surface" (exn : exn)])
    in
    let submitted = Eio.Stream.create 16 in
    Keyboard.watch_exn
      reg
      ~password
      ~layout
      ~on_submit:(fun () ->
        (* Snapshot (and zero) the buffer now: verification can take ~2s (pam_unix
           fail delay), and anything typed during it must not be wiped by a later
           failure. *)
        Eio.Stream.add submitted (Password.take_secret password))
      ~on_change:(fun () ->
        status := Auth.Status.Idle;
        redraw_all ());
    (* Authenticators race the lock: the first PAM success unlocks. Password runs
       on each Enter; a failed attempt clears the field. Fingerprint will slot in
       here as another fiber. *)
    let authenticate_password () =
      let rec loop () =
        let attempt = Eio.Stream.take submitted in
        status := Auth.Status.Verifying;
        redraw_all ();
        let succeeded =
          Exn.protect
            ~finally:(fun () -> Password.wipe_secret attempt)
            ~f:(fun () ->
              try
                Auth.check_password_exn
                  ~service:(Config.pam_service config)
                  ~user
                  ~password:attempt
              with
              | Eio.Cancel.Cancelled _ as cancel -> raise cancel
              | exn ->
                eprint_s [%message "wlock: PAM error" (exn : exn)];
                false)
        in
        if succeeded
        then Lock.unlock_exn lock
        else (
          status := Auth.Status.Failed;
          redraw_all ());
        loop ()
      in
      loop ()
    in
    let tick_clock () =
      let rec loop () =
        redraw_all ();
        Eio.Time.sleep env#clock 1.0;
        loop ()
      in
      loop ()
    in
    let authenticate_fingerprint ~service () =
      let rec loop () =
        let succeeded =
          try Auth.check_fingerprint_exn ~service ~user with
          | Eio.Cancel.Cancelled _ as cancel -> raise cancel
          | exn ->
            eprint_s [%message "wlock: fingerprint PAM error" (exn : exn)];
            false
        in
        if succeeded
        then Lock.unlock_exn lock
        else (* failed swipe / no reader: pause so we don't spin *)
          Eio.Time.sleep env#clock 1.0;
        loop ()
      in
      loop ()
    in
    let authenticators =
      let fingerprint =
        match Config.fingerprint_service config with
        | None -> []
        | Some service -> [ authenticate_fingerprint ~service ]
      in
      tick_clock :: authenticate_password :: fingerprint
    in
    let outcome =
      Eio.Fiber.first
        (fun () -> Lock.await lock)
        (fun () ->
           Eio.Fiber.all authenticators;
           (* The fibers above loop forever; only [Lock.await] resolves the race. *)
           assert false)
    in
    match outcome with
    | Done ->
      Client.sync display;
      Client.stop display;
      Ok ()
    | Denied ->
      Client.stop display;
      Or_error.error_s [%message "failed to lock session"])
;;

let () =
  Command.basic_or_error
    ~summary:"A simple Wayland screenlocker"
    (let%map_open.Command fg =
       flag
         "-fg"
         (optional_with_default Color.white Color.arg_type)
         ~doc:"COLOR foreground color"
     and verifying_fg =
       flag
         "-verifying-fg"
         (optional_with_default Color.yellow Color.arg_type)
         ~doc:"COLOR foreground color"
     and failure_fg =
       flag
         "-failure-fg"
         (optional_with_default Color.red Color.arg_type)
         ~doc:"COLOR foreground color"
     and bg =
       flag
         "-bg"
         (optional_with_default Color.black Color.arg_type)
         ~doc:"COLOR background color"
     and font =
       flag "-font" (optional_with_default "Noto Sans Mono" string) ~doc:"FONT font face"
     and pam_service =
       flag
         "-pam-service"
         (optional_with_default "wlock" string)
         ~doc:"SERVICE PAM service name (default: wlock)"
     and fingerprint_service =
       flag
         "-fingerprint-service"
         (optional string)
         ~doc:"SERVICE enable fingerprint via this PAM service (e.g. wlock-fingerprint)"
     in
     fun () ->
       run_exn
         (Config.create
            ~fg
            ~verifying_fg
            ~failure_fg
            ~bg
            ~font
            ~pam_service
            ~fingerprint_service)
       |> Eio_main.run)
  |> Command_unix.run
;;

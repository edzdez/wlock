open! Core
open Wayland

let run config env =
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
    let surfaces = Int32.Table.create () in
    let redraw_all () =
      Hashtbl.iter surfaces ~f:(fun surface ->
        try Surface.redraw_exn surface with
        | exn -> eprint_s [%message "failed to redraw lock surface" (exn : exn)])
    in
    Output.track_exn
      (Client.wl_display display)
      ~on_added:(fun output ->
        try
          let surface =
            Surface.create_exn
              ~compositor
              ~shm
              ~lock:(Lock.proxy lock)
              ~output:(Output.proxy output)
              ~scale:(fun () -> Output.scale output)
              ~password
              ~layout
              ~status
              ~config
          in
          Hashtbl.set surfaces ~key:(Output.name output) ~data:surface
        with
        | exn -> eprint_s [%message "failed to create lock surface" (exn : exn)])
      ~on_removed:(fun name ->
        Option.iter (Hashtbl.find_and_remove surfaces name) ~f:(fun surface ->
          try Surface.destroy_exn surface with
          | exn -> eprint_s [%message "failed to destroy lock surface" (exn : exn)]));
    Client.sync display;
    let submitted = Eio.Stream.create 128 in
    Keyboard.watch_exn
      reg
      ~password
      ~layout
      ~on_submit:(fun () -> Eio.Stream.add submitted (Password.take_secret password))
      ~on_change:(fun () ->
        status := Auth.Status.Idle;
        redraw_all ());
    let tick_clock () =
      while true do
        redraw_all ();
        Eio.Time.sleep env#clock 1.0
      done
    in
    let authenticate_password () =
      while true do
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
                eprint_s [%message "PAM error" (exn : exn)];
                false)
        in
        match succeeded with
        | true -> Lock.unlock_exn lock
        | false ->
          status := Auth.Status.Failed;
          redraw_all ()
      done
    in
    let authenticate_fingerprint ~service () =
      while true do
        let succeeded =
          try Auth.check_fingerprint_exn ~service ~user with
          | Eio.Cancel.Cancelled _ as cancel -> raise cancel
          | exn ->
            eprint_s [%message "wlock: fingerprint PAM error" (exn : exn)];
            false
        in
        match succeeded with
        | true -> Lock.unlock_exn lock
        | false -> Eio.Time.sleep env#clock 1.0
      done
    in
    let authenticators =
      let fingerprint =
        match Config.fingerprint_service config with
        | None -> []
        | Some service -> [ authenticate_fingerprint ~service ]
      in
      tick_clock :: authenticate_password :: fingerprint
    in
    List.iter authenticators ~f:(Eio.Fiber.fork ~sw);
    let code =
      match Lock.await lock with
      | Done ->
        Client.sync display;
        0
      | Denied ->
        eprint_s [%message "failed to lock session"];
        1
    in
    Stdlib.exit code)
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
     and prompt =
       flag "-prompt" (optional_with_default "Password:" string) ~doc:"STRING prompt"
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
       run
         (Config.create
            ~fg
            ~verifying_fg
            ~failure_fg
            ~bg
            ~font
            ~prompt
            ~pam_service
            ~fingerprint_service)
       |> Eio_main.run)
  |> Command_unix.run
;;

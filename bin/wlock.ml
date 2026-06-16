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
    let lock = Lock.acquire_exn reg in
    let surfaces =
      List.map (Output.bind_all_exn reg) ~f:(fun output ->
        Surface.create_exn
          ~compositor
          ~shm
          ~lock:(Lock.proxy lock)
          ~output:(Output.proxy output)
          ~config)
    in
    Keyboard.watch_exn reg ~on_escape:(fun () -> Lock.unlock_exn lock);
    let outcome =
      Eio.Fiber.first
        (fun () -> Lock.await lock)
        (fun () ->
           let rec loop () =
             List.iter surfaces ~f:(fun surface ->
               try Surface.redraw_exn surface with
               | exn ->
                 eprint_s [%message "wlock: failed to redraw lock surface" (exn : exn)]);
             Eio.Time.sleep env#clock 1.0;
             loop ()
           in
           loop ())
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
     and bg =
       flag
         "-bg"
         (optional_with_default Color.black Color.arg_type)
         ~doc:"COLOR background color"
     and format =
       flag
         "-format"
         (optional_with_default "%I:%M:%S %p" string)
         ~doc:"STRING datetime format string"
     in
     fun () -> run_exn (Config.create ~fg ~bg ~format) |> Eio_main.run)
  |> Command_unix.run
;;

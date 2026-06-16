open! Core
open Wayland

let run ~bg env =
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
    let lock = Lock.acquire reg in
    let _surfaces =
      List.map (Output.bind_all reg) ~f:(fun output ->
        Surface.create
          ~compositor
          ~shm
          ~bg
          ~lock:(Lock.proxy lock)
          ~output:(Output.proxy output))
    in
    Keyboard.watch reg ~on_escape:(fun () -> Lock.unlock lock);
    match Lock.await lock with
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
    (let%map_open.Command bg =
       flag
         "-bg"
         (optional_with_default Color.black Color.arg_type)
         ~doc:"COLOR background color"
     in
     fun () -> run ~bg |> Eio_main.run)
  |> Command_unix.run
;;

open! Core
open Wayland
open Wlock_protocols.Ext_session_lock_v1_client

type t = { redraw : unit -> unit }

let make_surface_handler () =
  object
    inherit [_] Wayland_client.Wl_surface.v1
    method private on_enter _ ~output:_ = ()
    method private on_leave _ ~output:_ = ()
    method private on_preferred_buffer_scale _ ~factor:_ = ()
    method private on_preferred_buffer_transform _ ~transform:_ = ()
  end
;;

let create_exn ~compositor ~shm ~lock ~output ~password ~layout ~status ~config =
  let wl_surface =
    Wayland_client.Wl_compositor.create_surface compositor (make_surface_handler ())
  in
  let current = ref None in
  let redraw () =
    match !current with
    | None -> ()
    | Some (width, height, frame) ->
      let cr = Cairo.create (Shm_buffer.image frame) in
      Render.draw cr ~width ~height ~password ~layout:!layout ~status:!status ~config;
      Shm_buffer.commit_pixels_exn frame;
      Wayland_client.Wl_surface.attach
        wl_surface
        ~buffer:(Some (Shm_buffer.buffer frame))
        ~x:0l
        ~y:0l;
      Wayland_client.Wl_surface.damage
        wl_surface
        ~x:0l
        ~y:0l
        ~width:(Int32.of_int_exn width)
        ~height:(Int32.of_int_exn height);
      Wayland_client.Wl_surface.commit wl_surface
  in
  let configure ~width ~height =
    let width = Int32.to_int_exn width
    and height = Int32.to_int_exn height in
    (match !current with
     | Some (w, h, _) when w = width && h = height -> ()
     | _ -> current := Some (width, height, Shm_buffer.create_exn ~shm ~width ~height));
    redraw ()
  in
  let (_ : _ Ext_session_lock_surface_v1.t) =
    Ext_session_lock_v1.get_lock_surface
      lock
      object
        inherit [_] Ext_session_lock_surface_v1.v1

        method private on_configure ls ~serial ~width ~height =
          Ext_session_lock_surface_v1.ack_configure ls ~serial;
          configure ~width ~height
      end
      ~surface:wl_surface
      ~output
  in
  { redraw }
;;

let redraw_exn { redraw } = redraw ()

open! Core
open Wayland
open Wlock_protocols.Ext_session_lock_v1_client

let background = Color.create ~r:255 ~g:0 ~b:0 |> ok_exn

let make_surface_handler () =
  object
    inherit [_] Wayland_client.Wl_surface.v1
    method private on_enter _ ~output:_ = ()
    method private on_leave _ ~output:_ = ()
    method private on_preferred_buffer_scale _ ~factor:_ = ()
    method private on_preferred_buffer_transform _ ~transform:_ = ()
  end
;;

let create ~compositor ~shm ~lock ~output =
  let surface =
    Wayland_client.Wl_compositor.create_surface compositor (make_surface_handler ())
  in
  Ext_session_lock_v1.get_lock_surface
    lock
    (object
       inherit [_] Ext_session_lock_surface_v1.v1

       method private on_configure ls ~serial ~width ~height =
         Ext_session_lock_surface_v1.ack_configure ls ~serial;
         let buffer = Shm_buffer.create ~shm ~width ~height ~color:background in
         Wayland_client.Wl_surface.attach surface ~buffer:(Some buffer) ~x:0l ~y:0l;
         Wayland_client.Wl_surface.damage surface ~x:0l ~y:0l ~width ~height;
         Wayland_client.Wl_surface.commit surface
     end)
    ~surface
    ~output
;;

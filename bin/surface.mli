open Wayland
open Wlock_protocols.Ext_session_lock_v1_client

type t

val create_exn
  :  compositor:[< `V3 | `V4 | `V5 | `V6 ] Wayland_client.Wl_compositor.t
  -> shm:[< `V1 | `V2 ] Wayland_client.Wl_shm.t
  -> lock:[< `V1 ] Ext_session_lock_v1.t
  -> output:([ `Wl_output ], _, [ `Client ]) Proxy.t
  -> scale:(unit -> int)
  -> password:Password.t
  -> layout:string option ref
  -> status:Auth.Status.t ref
  -> config:Config.t
  -> t

val redraw_exn : t -> unit
val destroy_exn : t -> unit

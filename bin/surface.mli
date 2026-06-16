open Wayland
open Wlock_protocols.Ext_session_lock_v1_client

val create
  :  compositor:[< `V1 | `V2 | `V3 | `V4 | `V5 | `V6 ] Wayland_client.Wl_compositor.t
  -> shm:[< `V1 | `V2 ] Wayland_client.Wl_shm.t
  -> bg:Color.t
  -> lock:([< `V1 ] as 'a) Ext_session_lock_v1.t
  -> output:([ `Wl_output ], _, [ `Client ]) Proxy.t
  -> 'a Ext_session_lock_surface_v1.t

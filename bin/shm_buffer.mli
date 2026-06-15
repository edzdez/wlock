open Wayland

val create
  :  shm:[< `V1 | `V2 ] Wayland_client.Wl_shm.t
  -> width:int32
  -> height:int32
  -> color:Color.t
  -> [ `V1 ] Wayland_client.Wl_buffer.t

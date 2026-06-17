open Wayland

type t

val create_exn
  :  shm:[< `V1 | `V2 ] Wayland_client.Wl_shm.t
  -> width:int
  -> height:int
  -> t

val buffer : t -> [ `V1 ] Wayland_client.Wl_buffer.t
val image : t -> Cairo.Surface.t
val commit_pixels_exn : t -> unit

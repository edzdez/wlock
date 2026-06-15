open Wayland

type t

val bind_all : Registry.t -> t list
val proxy : t -> ([ `Wl_output ], [ `V1 | `V2 | `V3 | `V4 ], [ `Client ]) Proxy.t

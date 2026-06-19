open! Core

type t

val name : t -> int32
val proxy : t -> ([ `Wl_output ], [ `V1 | `V2 | `V3 | `V4 ], [ `Client ]) Wayland.Proxy.t

(** The output's integer scale factor (1 for non-HiDPI). *)
val scale : t -> int

(** Track wl_output globals live, calling [on_added] for each (new and existing) output
    and [on_removed] when it disappears. *)
val track_exn
  :  [ `V1 ] Wayland.Wayland_client.Wl_display.t
  -> on_added:(t -> unit)
  -> on_removed:(int32 -> unit)
  -> unit

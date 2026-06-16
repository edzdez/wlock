open Wayland

(** Bind the seat's keyboard and call [on_escape] when Escape is pressed. *)
val watch_exn : Registry.t -> on_escape:(unit -> unit) -> unit

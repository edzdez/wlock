open! Core

(** Bind the seat's keyboard and feed typed characters into [password]. *)
val watch_exn
  :  Wayland.Registry.t
  -> password:Password.t
  -> layout:string option ref
  -> on_submit:(unit -> unit)
  -> on_change:(unit -> unit)
  -> unit

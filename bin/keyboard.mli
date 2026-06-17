open! Core
open Wayland

(** Bind the seat's keyboard and feed typed characters into [password]. Calls
    [on_change] whenever the password changes (Backspace/Escape/text) and
    [on_submit] when Enter is pressed. *)
val watch_exn
  :  Registry.t
  -> password:Password.t
  -> layout:string option ref
  -> on_submit:(unit -> unit)
  -> on_change:(unit -> unit)
  -> unit

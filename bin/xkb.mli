open! Core

type t

module Key : sig
  type t =
    | Enter
    | Backspace
    | Escape
    | Text of string
    | Ignore
end

(** Build keymap + state from a wl_keyboard keymap fd (format xkb_v1). Closes [fd]. *)
val create_from_fd_exn : fd:Core_unix.File_descr.t -> size:int -> t

val update_mask
  :  t
  -> depressed:int32
  -> latched:int32
  -> locked:int32
  -> group:int32
  -> unit

(** Classify a wl_keyboard keycode (raw evdev code) in the current state. *)
val key : t -> keycode:int32 -> Key.t

(** Name of the active layout, e.g. ["English (US)"]; [None] if unavailable. *)
val layout_name : t -> string option

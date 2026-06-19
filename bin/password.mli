open! Core

type t

val create : unit -> t
val length : t -> int
val add_utf8 : t -> string -> unit
val delete_last : t -> unit
val clear : t -> unit

(** Copy out the current secret (exact length) and zero the buffer. The caller
    owns the returned bytes and must [wipe_secret] them after use. *)
val take_secret : t -> Bytes.t

(** Zero a secret returned by [take_secret]. *)
val wipe_secret : Bytes.t -> unit

open! Core

type t

val create : unit -> t
val length : t -> int
val to_string : t -> string
val add_utf8 : t -> string -> unit
val delete_last : t -> unit
val clear : t -> unit

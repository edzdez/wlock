open! Core

type t

val create : r:int -> g:int -> b:int -> t Or_error.t
val r : t -> Char.t
val g : t -> Char.t
val b : t -> Char.t

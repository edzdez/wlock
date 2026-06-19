open! Core

type t

val create : r:int -> g:int -> b:int -> t Or_error.t
val create_exn : r:int -> g:int -> b:int -> t
val r : t -> Char.t
val g : t -> Char.t
val b : t -> Char.t
val arg_type : t Command.Arg_type.t
val black : t
val white : t
val yellow : t
val red : t

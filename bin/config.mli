open! Core

type t

val create : fg:Color.t -> bg:Color.t -> format:string -> t
val fg : t -> Color.t
val bg : t -> Color.t
val format : t -> string

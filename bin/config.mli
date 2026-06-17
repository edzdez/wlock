open! Core

type t

val create : fg:Color.t -> bg:Color.t -> t
val fg : t -> Color.t
val bg : t -> Color.t

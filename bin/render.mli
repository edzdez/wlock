open! Core

val draw
  :  Cairo.context
  -> width:int
  -> height:int
  -> password:Password.t
  -> layout:string option
  -> config:Config.t
  -> unit

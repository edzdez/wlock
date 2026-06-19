open! Core

val draw
  :  Cairo.context
  -> width:int
  -> height:int
  -> password:Password.t
  -> layout:string option
  -> status:Auth.Status.t
  -> config:Config.t
  -> unit

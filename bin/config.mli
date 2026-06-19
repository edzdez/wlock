open! Core

type t

val create
  :  fg:Color.t
  -> verifying_fg:Color.t
  -> failure_fg:Color.t
  -> bg:Color.t
  -> font:string
  -> prompt:string
  -> pam_service:string
  -> fingerprint_service:string option
  -> t

val fg : t -> Color.t
val verifying_fg : t -> Color.t
val failure_fg : t -> Color.t
val bg : t -> Color.t
val font : t -> string
val prompt : t -> string
val pam_service : t -> string
val fingerprint_service : t -> string option

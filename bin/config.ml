open! Core

type t =
  { fg : Color.t
  ; verifying_fg : Color.t
  ; failure_fg : Color.t
  ; bg : Color.t
  ; font : string
  ; prompt : string
  ; pam_service : string
  ; fingerprint_service : string option
  }
[@@deriving fields ~getters]

let create
      ~fg
      ~verifying_fg
      ~failure_fg
      ~bg
      ~font
      ~prompt
      ~pam_service
      ~fingerprint_service
  =
  { fg; verifying_fg; failure_fg; bg; font; prompt; pam_service; fingerprint_service }
;;

open! Core

type t =
  { fg : Color.t
  ; bg : Color.t
  ; font : string
  }
[@@deriving fields ~getters]

let create ~fg ~bg ~font = { fg; bg; font }

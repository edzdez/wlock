open! Core

type t =
  { fg : Color.t
  ; bg : Color.t
  ; format : string
  }
[@@deriving fields ~getters]

let create ~fg ~bg ~format = { fg; bg; format }

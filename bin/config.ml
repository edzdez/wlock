open! Core

type t =
  { fg : Color.t
  ; bg : Color.t
  }
[@@deriving fields ~getters]

let create ~fg ~bg = { fg; bg }

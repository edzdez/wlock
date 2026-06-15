open! Core

type t =
  { r : Char.t
  ; g : Char.t
  ; b : Char.t
  }

let create ~r ~g ~b =
  match Char.of_int r, Char.of_int g, Char.of_int b with
  | Some r, Some g, Some b -> Ok { r; g; b }
  | _ -> Or_error.error_s [%message "invalid color" (r : int) (g : int) (b : int)]
;;

let r { r; _ } = r
let g { g; _ } = g
let b { b; _ } = b

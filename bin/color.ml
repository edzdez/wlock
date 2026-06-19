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

let create_exn ~r ~g ~b = create ~r ~g ~b |> ok_exn
let r { r; _ } = r
let g { g; _ } = g
let b { b; _ } = b

let arg_type =
  Command.Arg_type.create (fun hex ->
    let hex = String.chop_prefix_if_exists ~prefix:"#" hex in
    match Scanf.sscanf_opt hex "%2x%2x%2x" (fun r g b -> create_exn ~r ~g ~b) with
    | None -> failwith "invalid color"
    | Some color -> color)
;;

let black = create_exn ~r:0 ~g:0 ~b:0
let white = create_exn ~r:255 ~g:255 ~b:255
let yellow = create_exn ~r:255 ~g:255 ~b:0
let red = create_exn ~r:255 ~g:0 ~b:0

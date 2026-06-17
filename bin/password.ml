open! Core

(* Each element is one UTF-8 character, so length and deletion are in characters
   rather than bytes. *)
type t = string Vec.t

let create () = Vec.create ~initial_capacity:64 ()
let length t = Vec.length t
let to_string t = String.concat (Vec.to_list t)
let add_utf8 t character = Vec.push_back t character
let delete_last t = if not (Vec.is_empty t) then Vec.pop_back_unit_exn t
let clear t = Vec.clear t

open! Core

(* The secret lives in one pre-allocated buffer we can zero on clear, rather than
   scattered immutable strings that linger in the heap. [capacity] caps the length;
   longer input is dropped. *)
let capacity = 1024

type t =
  { bytes : Bytes.t
  ; mutable length : int (* bytes used *)
  ; mutable chars : int (* characters typed (one per keystroke), for the dots *)
  }

let create () = { bytes = Bytes.make capacity '\000'; length = 0; chars = 0 }
let length t = t.chars

let wipe t ~pos ~len =
  for i = pos to pos + len - 1 do
    Bytes.set t.bytes i '\000'
  done
;;

let add_utf8 t character =
  let n = String.length character in
  if t.length + n <= capacity
  then (
    Bytes.From_string.blit ~src:character ~src_pos:0 ~dst:t.bytes ~dst_pos:t.length ~len:n;
    t.length <- t.length + n;
    t.chars <- t.chars + 1)
;;

let is_continuation byte = Char.to_int byte land 0xc0 = 0x80

let delete_last t =
  if t.length > 0
  then (
    let start = ref (t.length - 1) in
    while !start > 0 && is_continuation (Bytes.get t.bytes !start) do
      decr start
    done;
    wipe t ~pos:!start ~len:(t.length - !start);
    t.length <- !start;
    t.chars <- t.chars - 1)
;;

let clear t =
  wipe t ~pos:0 ~len:t.length;
  t.length <- 0;
  t.chars <- 0
;;

let wipe_secret secret =
  for i = 0 to Bytes.length secret - 1 do
    Bytes.set secret i '\000'
  done
;;

let take_secret t =
  let secret = Bytes.sub t.bytes ~pos:0 ~len:t.length in
  clear t;
  secret
;;

open! Core

module Status = struct
  type t =
    | Idle
    | Verifying
    | Failed
end

(* Runs the blocking PAM check on a system thread so the lock UI keeps redrawing.
   Generic conversation lives in [Pam]; here we just answer the password prompt. *)
let check_password_exn ~service ~user ~password =
  Eio_unix.run_in_systhread (fun () ->
    Pam.authenticate_exn ~service ~user ~converse:(fun ~style ~message:_ ->
      match style with
      (* [unsafe_to_string] shares [password]'s bytes; the conversation strdup's a
         C-heap copy before we return, so it is safe to wipe afterwards. *)
      | Pam.Style.Prompt_echo_off ->
        Some (Bytes.unsafe_to_string ~no_mutation_while_string_reachable:password)
      | Prompt_echo_on | Error_msg | Text_info | Other _ -> None))
;;

(* pam_fprintd drives the reader itself and only emits info/error messages (no
   prompt needs a reply), so the conversation just ignores them. Blocks until a
   swipe succeeds, fails, or the attempt limit is reached. *)
let check_fingerprint_exn ~service ~user =
  Eio_unix.run_in_systhread (fun () ->
    Pam.authenticate_exn ~service ~user ~converse:(fun ~style:_ ~message:_ -> None))
;;

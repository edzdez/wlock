open! Core

module Status = struct
  type t =
    | Idle
    | Verifying
    | Failed
end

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

let check_fingerprint_exn ~service ~user =
  Eio_unix.run_in_systhread (fun () ->
    Pam.authenticate_exn ~service ~user ~converse:(fun ~style:_ ~message:_ -> None))
;;

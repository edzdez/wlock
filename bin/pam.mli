open! Core

module Style : sig
  type t =
    | Prompt_echo_off
    | Prompt_echo_on
    | Error_msg
    | Text_info
    | Other of int
end

(** Run one PAM authentication against [service] (an /etc/pam.d/[service] config)
    for [user]. [converse] answers each PAM message: return [Some reply] for
    prompts (e.g. the password on [Prompt_echo_off]) and [None] otherwise. Returns
    whether authentication succeeded. Blocking — run via [Eio_unix.run_in_systhread]. *)
val authenticate_exn
  :  service:string
  -> user:string
  -> converse:(style:Style.t -> message:string -> string option)
  -> bool

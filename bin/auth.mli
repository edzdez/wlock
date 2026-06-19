open! Core

module Status : sig
  type t =
    | Idle
    | Verifying
    | Failed
end

(** Verify [password] for [user] against the [service] PAM stack, off the main
    fiber (so the clock keeps ticking). Raises only on PAM setup failure. *)
val check_password_exn : service:string -> user:string -> password:Bytes.t -> bool

(** Wait for [user] to authenticate via fingerprint against the [service] PAM
    stack (pam_fprintd), off the main fiber. Returns whether it succeeded. *)
val check_fingerprint_exn : service:string -> user:string -> bool

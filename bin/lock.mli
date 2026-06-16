open Wayland
open Wlock_protocols.Ext_session_lock_v1_client

module Outcome : sig
  type t =
    | Done
    | Denied
end

type t

val acquire_exn : Registry.t -> t
val proxy : t -> [ `V1 ] Ext_session_lock_v1.t
val unlock_exn : t -> unit
val await : t -> Outcome.t

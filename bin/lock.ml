open! Core
open Wayland
open Wlock_protocols.Ext_session_lock_v1_client

module Outcome = struct
  type t =
    | Done
    | Denied
end

type t =
  { proxy : [ `V1 ] Ext_session_lock_v1.t
  ; outcome : Outcome.t Eio.Promise.t
  ; locked : bool ref
  ; finish : Outcome.t -> unit
  }

let acquire_exn reg =
  let locked = ref false in
  let outcome, resolve = Eio.Promise.create () in
  let finish o =
    try Eio.Promise.resolve resolve o with
    | _ -> ()
  in
  let mgr = Registry.bind reg (new Ext_session_lock_manager_v1.v1) in
  let proxy =
    Ext_session_lock_manager_v1.lock
      mgr
      object
        inherit [_] Ext_session_lock_v1.v1
        method private on_locked _ = locked := true

        method private on_finished p =
          let outcome =
            match !locked with
            | true ->
              Ext_session_lock_v1.unlock_and_destroy p;
              Outcome.Done
            | false ->
              Ext_session_lock_v1.destroy p;
              Denied
          in
          finish outcome
      end
  in
  { proxy; outcome; locked; finish }
;;

let unlock_exn { locked; proxy; finish; _ } =
  match !locked with
  | true ->
    Ext_session_lock_v1.unlock_and_destroy proxy;
    finish Outcome.Done
  | false -> ()
;;

let proxy { proxy; _ } = proxy
let await { outcome; _ } = Eio.Promise.await outcome

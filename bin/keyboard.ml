open! Core
open Wayland

let escape = 1l

let make_keyboard_handler ~on_escape =
  object
    inherit [_] Wayland_client.Wl_keyboard.v1
    method private on_keymap _ ~format:_ ~fd ~size:_ = Core_unix.close fd
    method private on_enter _ ~serial:_ ~surface:_ ~keys:_ = ()
    method private on_leave _ ~serial:_ ~surface:_ = ()

    method private on_key _ ~serial:_ ~time:_ ~key ~state =
      match (state : Wayland_client.Wl_keyboard.Key_state.t) with
      | Pressed when Int32.(key = escape) -> on_escape ()
      | Pressed | Released | Repeated -> ()

    method
      private on_modifiers
      _
      ~serial:_
      ~mods_depressed:_
      ~mods_latched:_
      ~mods_locked:_
      ~group:_ =
      ()

    method private on_repeat_info _ ~rate:_ ~delay:_ = ()
  end
;;

let watch_exn reg ~on_escape =
  let keyboard = ref None in
  ignore
    (Registry.bind
       reg
       object
         inherit [_] Wayland_client.Wl_seat.v1
         method private on_name _ ~name:_ = ()

         method private on_capabilities s ~capabilities =
           let has_keyboard =
             not
               Int32.(
                 bit_and capabilities Wayland_client.Wl_seat.Capability.keyboard = 0l)
           in
           match has_keyboard && Option.is_none !keyboard with
           | true ->
             keyboard
             := Some
                  (Wayland_client.Wl_seat.get_keyboard
                     s
                     (make_keyboard_handler ~on_escape))
           | false -> ()
       end
     : _ Wayland_client.Wl_seat.t)
;;

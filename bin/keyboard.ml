open! Core
open Wayland

let make_keyboard_handler ~password ~layout ~on_submit ~on_change =
  let xkb = ref None in
  object
    inherit [_] Wayland_client.Wl_keyboard.v1

    method private on_keymap _ ~format ~fd ~size =
      match (format : Wayland_client.Wl_keyboard.Keymap_format.t) with
      | Xkb_v1 ->
        let state = Xkb.create_from_fd_exn ~fd ~size:(Int32.to_int_exn size) in
        xkb := Some state;
        layout := Xkb.layout_name state;
        on_change ()
      | No_keymap -> Core_unix.close fd

    method private on_enter _ ~serial:_ ~surface:_ ~keys:_ = ()
    method private on_leave _ ~serial:_ ~surface:_ = ()

    method private on_key _ ~serial:_ ~time:_ ~key ~state =
      match (state : Wayland_client.Wl_keyboard.Key_state.t) with
      | Released | Repeated -> ()
      | Pressed ->
        Option.iter !xkb ~f:(fun xkb ->
          match Xkb.key xkb ~keycode:key with
          | Enter -> on_submit ()
          | Backspace ->
            Password.delete_last password;
            on_change ()
          | Escape ->
            Password.clear password;
            on_change ()
          | Text character ->
            Password.add_utf8 password character;
            on_change ()
          | Ignore -> ())

    method
      private on_modifiers
      _
      ~serial:_
      ~mods_depressed
      ~mods_latched
      ~mods_locked
      ~group =
      Option.iter !xkb ~f:(fun xkb ->
        Xkb.update_mask
          xkb
          ~depressed:mods_depressed
          ~latched:mods_latched
          ~locked:mods_locked
          ~group;
        let current = Xkb.layout_name xkb in
        match !layout, current with
        | Some l, Some c when not (String.equal l c) ->
          layout := current;
          on_change ()
        | _ -> ())

    method private on_repeat_info _ ~rate:_ ~delay:_ = ()
  end
;;

let watch_exn reg ~password ~layout ~on_submit ~on_change =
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
                     (make_keyboard_handler ~password ~layout ~on_submit ~on_change))
           | false -> ()
       end
     : _ Wayland_client.Wl_seat.t)
;;

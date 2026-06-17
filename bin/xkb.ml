open! Core

(* Minimal ctypes-foreign bindings to libxkbcommon, enough to turn wl_keyboard
   keycodes into UTF-8 text and recognise the editing keys. *)

let lib = Dl.dlopen ~filename:"libxkbcommon.so.0" ~flags:Dl.[ RTLD_NOW ]
let foreign name typ = Foreign.foreign ~from:lib name typ
let context_new = foreign "xkb_context_new" Ctypes.(int @-> returning (ptr void))

let keymap_new_from_string =
  foreign
    "xkb_keymap_new_from_string"
    Ctypes.(ptr void @-> string @-> int @-> int @-> returning (ptr void))
;;

let state_new = foreign "xkb_state_new" Ctypes.(ptr void @-> returning (ptr void))

let state_update_mask =
  foreign
    "xkb_state_update_mask"
    Ctypes.(ptr void @-> int @-> int @-> int @-> int @-> int @-> int @-> returning int)
;;

let state_key_get_one_sym =
  foreign "xkb_state_key_get_one_sym" Ctypes.(ptr void @-> int @-> returning int)
;;

let state_key_get_utf8 =
  foreign
    "xkb_state_key_get_utf8"
    Ctypes.(ptr void @-> int @-> ptr char @-> size_t @-> returning int)
;;

let state_get_keymap =
  foreign "xkb_state_get_keymap" Ctypes.(ptr void @-> returning (ptr void))
;;

let keymap_num_layouts =
  foreign "xkb_keymap_num_layouts" Ctypes.(ptr void @-> returning int)
;;

let keymap_layout_get_name =
  foreign "xkb_keymap_layout_get_name" Ctypes.(ptr void @-> int @-> returning string_opt)
;;

let state_layout_index_is_active =
  foreign
    "xkb_state_layout_index_is_active"
    Ctypes.(ptr void @-> int @-> int @-> returning int)
;;

(* https://xkbcommon.org keymap format and compile flags *)
let format_text_v1 = 1
let no_flags = 0

(* From xkbcommon-keysyms.h *)
let key_return = 0xff0d
let key_kp_enter = 0xff8d
let key_backspace = 0xff08
let key_escape = 0xff1b

(* From enum xkb_state_component: XKB_STATE_LAYOUT_EFFECTIVE. *)
let layout_effective = 1 lsl 7

(* The wl_keyboard key event reports raw evdev codes; xkb keycodes are offset. *)
let evdev_offset = 8

type t = { state : unit Ctypes.ptr }

module Key = struct
  type t =
    | Enter
    | Backspace
    | Escape
    | Text of string
    | Ignore
end

let create_from_fd_exn ~fd ~size =
  let data =
    Core_unix.map_file fd Bigarray.char Bigarray.c_layout ~shared:false [| size |]
    |> Bigarray.array1_of_genarray
  in
  (* The keymap is a NUL-terminated string of [size] bytes (NUL included). *)
  let keymap_string =
    Ctypes.string_from_ptr (Ctypes.bigarray_start Ctypes.array1 data) ~length:(size - 1)
  in
  Core_unix.close fd;
  let context = context_new no_flags in
  if Ctypes.is_null context then failwith "xkb_context_new failed";
  let keymap = keymap_new_from_string context keymap_string format_text_v1 no_flags in
  if Ctypes.is_null keymap then failwith "xkb_keymap_new_from_string failed";
  let state = state_new keymap in
  if Ctypes.is_null state then failwith "xkb_state_new failed";
  { state }
;;

let update_mask t ~depressed ~latched ~locked ~group =
  let i = Int32.to_int_exn in
  ignore
    (state_update_mask t.state (i depressed) (i latched) (i locked) 0 0 (i group) : int)
;;

let utf8 t ~keycode =
  let count = 64 in
  let buffer = Ctypes.allocate_n Ctypes.char ~count in
  let length = state_key_get_utf8 t.state keycode buffer (Unsigned.Size_t.of_int count) in
  if length <= 0
  then ""
  else Ctypes.string_from_ptr buffer ~length:(min length (count - 1))
;;

let key t ~keycode =
  let keycode = Int32.to_int_exn keycode + evdev_offset in
  let sym = state_key_get_one_sym t.state keycode in
  if sym = key_return || sym = key_kp_enter
  then Key.Enter
  else if sym = key_backspace
  then Key.Backspace
  else if sym = key_escape
  then Key.Escape
  else (
    let text = utf8 t ~keycode in
    (* Drop control characters (Tab, etc.) that aren't real input. *)
    if String.is_empty text || Char.to_int text.[0] < 0x20
    then Key.Ignore
    else Key.Text text)
;;

(* The human-readable name of the active layout, e.g. "English (US)". *)
let layout_name t =
  let keymap = state_get_keymap t.state in
  let count = keymap_num_layouts keymap in
  let rec find index =
    if index >= count
    then None
    else if state_layout_index_is_active t.state index layout_effective > 0
    then keymap_layout_get_name keymap index
    else find (index + 1)
  in
  find 0
;;

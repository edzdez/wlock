open! Core

let channel c = Float.of_int (Char.to_int c) /. 255.

let set_color cr color =
  Cairo.set_source_rgb
    cr
    (channel (Color.r color))
    (channel (Color.g color))
    (channel (Color.b color))
;;

let get_date () =
  let now = Time_ns.now () in
  let zone = force Timezone.local in
  Time_ns_unix.format ~zone now "%A %D %T"
;;

let get_prompt () =
  let user =
    match Sys.getenv "USER" with
    | Some user -> user
    | None -> "user"
  in
  let host =
    match Sys.getenv "HOSTNAME" with
    | Some host -> host
    | None -> "hostname"
  in
  [%string "%{user}@%{host}"]
;;

let draw cr ~width ~height ~password ~layout ~status ~config =
  Cairo.rectangle cr 0. 0. ~w:(Float.of_int width) ~h:(Float.of_int height);
  set_color cr (Config.bg config);
  Cairo.fill cr;
  Cairo.select_font_face cr (Config.font config) ~weight:Cairo.Bold;
  Cairo.set_font_size cr 24.;
  let date = get_date () in
  let date_ext = Cairo.text_extents cr date in
  Cairo.move_to
    cr
    ((Float.of_int width -. date_ext.width) /. 2.)
    (((Float.of_int height -. date_ext.height) /. 2.) -. (1.75 *. date_ext.height));
  set_color cr (Config.fg config);
  Cairo.show_text cr date;
  Cairo.set_font_size cr 16.;
  let prompt = get_prompt () in
  let prompt_ext = Cairo.text_extents cr prompt in
  Cairo.move_to
    cr
    ((Float.of_int width -. prompt_ext.width) /. 2.)
    (((Float.of_int height -. prompt_ext.height) /. 2.) -. (1.5 *. prompt_ext.height));
  Cairo.show_text cr prompt;
  let kb_layout = Option.value layout ~default:"" in
  let kb_layout_ext = Cairo.text_extents cr kb_layout in
  Cairo.move_to
    cr
    ((Float.of_int width -. kb_layout_ext.width) /. 2.)
    (((Float.of_int height -. kb_layout_ext.height) /. 2.) +. (1.5 *. prompt_ext.height));
  Cairo.show_text cr kb_layout;
  let feedback =
    match status with
    | Auth.Status.Idle -> String.init (Password.length password) ~f:(fun _ -> '*')
    | Verifying ->
      set_color cr (Config.verifying_fg config);
      "Verifying..."
    | Failed ->
      set_color cr (Config.failure_fg config);
      "Failed!"
  in
  let feedback_ext = Cairo.text_extents cr feedback in
  Cairo.move_to
    cr
    ((Float.of_int width -. feedback_ext.width) /. 2.)
    ((Float.of_int height -. feedback_ext.height) /. 2.);
  Cairo.show_text cr feedback
;;

open! Core

let channel c = Float.of_int (Char.to_int c) /. 255.

let set_color cr color =
  Cairo.set_source_rgb
    cr
    (channel (Color.r color))
    (channel (Color.g color))
    (channel (Color.b color))
;;

let get_prompt ~format () =
  let now = Time_ns.now () in
  let zone = force Timezone.local in
  Time_ns_unix.format ~zone now format
;;

let draw cr ~width ~height ~config =
  Cairo.select_font_face cr "Noto Sans Mono" ~weight:Cairo.Bold;
  Cairo.set_font_size cr 48.;
  Cairo.rectangle cr 0. 0. ~w:(Float.of_int width) ~h:(Float.of_int height);
  set_color cr (Config.bg config);
  Cairo.fill cr;
  let prompt = get_prompt ~format:(Config.format config) () in
  let e = Cairo.text_extents cr prompt in
  Cairo.move_to
    cr
    ((Float.of_int width -. e.width) /. 2.)
    ((Float.of_int height -. e.height) /. 2.);
  set_color cr (Config.fg config);
  Cairo.show_text cr prompt
;;
(* TODO: show [*]s equal to the number of characters typed so far *)

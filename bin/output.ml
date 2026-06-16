open! Core
open Wayland

type t = ([ `Wl_output ], [ `V1 | `V2 | `V3 | `V4 ], [ `Client ]) Proxy.t

let make_output_handler () =
  object
    inherit [_] Wayland_client.Wl_output.v1
    method private on_mode _ ~flags:_ ~width:_ ~height:_ ~refresh:_ = ()
    method private on_done _ = ()
    method private on_scale _ ~factor:_ = ()
    method private on_name _ ~name:_ = ()
    method private on_description _ ~description:_ = ()

    method
      private on_geometry
      _
      ~x:_
      ~y:_
      ~physical_width:_
      ~physical_height:_
      ~subpixel:_
      ~make:_
      ~model:_
      ~transform:_ =
      ()
  end
;;

let bind_all_exn reg =
  let raw_registry = Registry.wl_registry reg in
  Registry.get reg "wl_output"
  |> List.map ~f:(fun { Registry.name; version } ->
    let handler = make_output_handler () in
    let version = Int32.min handler#max_version version in
    Wayland_client.Wl_registry.bind raw_registry ~name (handler, version))
;;

let proxy t = t

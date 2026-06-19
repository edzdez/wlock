open! Core
open Wayland

type t =
  { name : int32
  ; proxy : ([ `Wl_output ], [ `V1 | `V2 | `V3 | `V4 ], [ `Client ]) Proxy.t
  ; scale : int ref
  }

let proxy t = t.proxy
let name t = t.name
let scale t = !(t.scale)

let make_output_handler ~scale =
  object
    inherit [_] Wayland_client.Wl_output.v1
    method private on_mode _ ~flags:_ ~width:_ ~height:_ ~refresh:_ = ()
    method private on_done _ = ()
    method private on_scale _ ~factor = scale := Int32.to_int_exn factor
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

let track_exn display ~on_added ~on_removed =
  let bound = Int32.Hash_set.create () in
  let registry = ref None in
  let bind_output ~name ~version =
    let scale = ref 1 in
    let handler = make_output_handler ~scale in
    let version = Int32.min handler#max_version version in
    let proxy =
      Wayland_client.Wl_registry.bind (Option.value_exn !registry) ~name (handler, version)
    in
    proxy, scale
  in
  registry
  := Some
       (Wayland_client.Wl_display.get_registry
          display
          object
            inherit [_] Wayland_client.Wl_registry.v1

            method private on_global _ ~name ~interface ~version =
              if String.equal interface "wl_output"
              then (
                let proxy, scale = bind_output ~name ~version in
                Hash_set.add bound name;
                on_added { name; proxy; scale })

            method private on_global_remove _ ~name =
              if Hash_set.mem bound name
              then (
                Hash_set.remove bound name;
                on_removed name)
          end)
;;

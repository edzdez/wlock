open! Core
open Wayland

type t =
  { buffer : [ `V1 ] Wayland_client.Wl_buffer.t
  ; image : Cairo.Surface.t
  ; commit_pixels : unit -> unit (* flush cairo and blit into the shm mmap *)
  }
[@@deriving fields ~getters]

let create_exn ~shm ~width ~height =
  let stride = Cairo.Image.stride_for_width Cairo.Image.RGB24 width in
  let size = stride * height in
  let path, fd =
    try
      Core_unix.mkstemp (Filename.concat (Sys.getenv_exn "XDG_RUNTIME_DIR") "wlock")
    with
    | exn -> raise_s [%message "failed to create shared memory buffer" (exn : exn)]
  in
  Core_unix.unlink path;
  Core_unix.ftruncate fd ~len:(Int64.of_int size);
  let data =
    Core_unix.map_file fd Bigarray.int8_unsigned Bigarray.c_layout ~shared:true [| size |]
    |> Bigarray.array1_of_genarray
  in
  let image = Cairo.Image.create Cairo.Image.RGB24 ~w:width ~h:height in
  let commit_pixels () =
    Cairo.Surface.flush image;
    Bigarray.Array1.blit (Cairo.Image.get_data8 image) data
  in
  let pool =
    Wayland_client.Wl_shm.create_pool
      shm
      (new Wayland_client.Wl_shm_pool.v1)
      ~fd
      ~size:(Int32.of_int_exn size)
  in
  let buffer =
    Wayland_client.Wl_shm_pool.create_buffer
      pool
      object
        inherit [_] Wayland_client.Wl_buffer.v1
        method private on_release _ = ()
      end
      ~offset:0l
      ~width:(Int32.of_int_exn width)
      ~height:(Int32.of_int_exn height)
      ~stride:(Int32.of_int_exn stride)
      ~format:Wayland_client.Wl_shm.Format.Xrgb8888
  in
  Wayland_client.Wl_shm_pool.destroy pool;
  Core_unix.close fd;
  { buffer; image; commit_pixels }
;;

let commit_pixels_exn { commit_pixels; _ } = commit_pixels ()

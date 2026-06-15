open! Core
open Wayland

let create ~shm ~width ~height ~color =
  let width = Int32.to_int_exn width
  and height = Int32.to_int_exn height in
  let stride = width * 4 in
  let size = stride * height in
  let path, fd =
    Core_unix.mkstemp (Filename.concat (Sys.getenv_exn "XDG_RUNTIME_DIR") "wlock")
  in
  Core_unix.unlink path;
  Core_unix.ftruncate fd ~len:(Int64.of_int size);
  let ba =
    Core_unix.map_file fd Bigarray.char Bigarray.c_layout ~shared:true [| size |]
    |> Bigarray.array1_of_genarray
  in
  for px = 0 to (width * height) - 1 do
    let o = px * 4 in
    Bigarray.Array1.set ba (o + 0) (Color.b color);
    Bigarray.Array1.set ba (o + 1) (Color.g color);
    Bigarray.Array1.set ba (o + 2) (Color.r color);
    Bigarray.Array1.set ba (o + 3) '\000'
  done;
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
  buffer
;;

open! Core
open Ctypes

(* Minimal libpam bindings: run one PAM authentication conversation. The
   conversation callback answers prompts via [converse]; this is generic over the
   method (password, fingerprint, ...) so each can run as its own conversation. *)

let libpam = Dl.dlopen ~filename:"libpam.so.0" ~flags:Dl.[ RTLD_NOW; RTLD_GLOBAL ]
let pam name typ = Foreign.foreign ~from:libpam name typ

(* libc allocators: PAM frees the responses we hand back, so they must be C-heap. *)
let calloc = Foreign.foreign "calloc" (size_t @-> size_t @-> returning (ptr void))
let strdup = Foreign.foreign "strdup" (string @-> returning (ptr char))
let pam_success = 0
let pam_disallow_null_authtok = 0x0002

module Style = struct
  type t =
    | Prompt_echo_off
    | Prompt_echo_on
    | Error_msg
    | Text_info
    | Other of int

  let of_int = function
    | 1 -> Prompt_echo_off
    | 2 -> Prompt_echo_on
    | 3 -> Error_msg
    | 4 -> Text_info
    | n -> Other n
  ;;
end

(* struct pam_message { int msg_style; const char *msg; } *)
module Message = struct
  type t

  let t : t structure typ = structure "pam_message"
  let msg_style = field t "msg_style" int
  let msg = field t "msg" string
  let () = seal t
end

(* struct pam_response { char *resp; int resp_retcode; } *)
module Response = struct
  type t

  let t : t structure typ = structure "pam_response"
  let resp = field t "resp" (ptr char)
  let _resp_retcode = field t "resp_retcode" int
  let () = seal t
end

let conv_funptr =
  Foreign.funptr
    ~runtime_lock:true
    (int @-> ptr (ptr Message.t) @-> ptr (ptr Response.t) @-> ptr void @-> returning int)
;;

(* struct pam_conv: the conv callback plus a void appdata_ptr *)
module Conv = struct
  type t

  let t : t structure typ = structure "pam_conv"
  let conv = field t "conv" conv_funptr
  let _appdata = field t "appdata_ptr" (ptr void)
  let () = seal t
end

let pam_start =
  pam "pam_start" (string @-> string @-> ptr Conv.t @-> ptr (ptr void) @-> returning int)
;;

let pam_authenticate =
  Foreign.foreign
    ~from:libpam
    ~release_runtime_lock:true
    "pam_authenticate"
    (ptr void @-> int @-> returning int)
;;

let pam_end = pam "pam_end" (ptr void @-> int @-> returning int)

let dispatch_conv ~converse num_msg msg resp _appdata =
  let responses =
    from_voidp
      Response.t
      (calloc
         (Unsigned.Size_t.of_int num_msg)
         (Unsigned.Size_t.of_int (sizeof Response.t)))
  in
  for i = 0 to num_msg - 1 do
    let message = !@(msg +@ i) in
    let style = Style.of_int (getf !@message Message.msg_style) in
    match converse ~style ~message:(getf !@message Message.msg) with
    | Some reply -> setf !@(responses +@ i) Response.resp (strdup reply)
    | None -> ()
  done;
  resp <-@ responses;
  pam_success
;;

let authenticate_exn ~service ~user ~converse =
  let dispatch = dispatch_conv ~converse in
  let conv = make Conv.t in
  setf conv Conv.conv dispatch;
  let handle = allocate (ptr void) null in
  let started = pam_start service user (addr conv) handle in
  if started <> pam_success then failwithf "pam_start failed (%d)" started ();
  let result = pam_authenticate !@handle pam_disallow_null_authtok in
  ignore (pam_end !@handle result : int);
  (* ctypes only holds callback closures weakly. pam_fprintd invokes the
     conversation seconds into pam_authenticate, so keep [dispatch] (and the
     struct holding it) reachable until here, or it is freed mid-call
     (CallToExpiredClosure). *)
  ignore (Sys.opaque_identity (dispatch, conv));
  result = pam_success
;;

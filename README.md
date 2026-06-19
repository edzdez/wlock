# wlock

A simple Wayland screen locker written in OCaml.
It uses the [`ext-session-lock-v1`](https://wayland.app/protocols/ext-session-lock-v1) protocol, reads input via [`libxkbcommon`](https://xkbcommon.org/), and authenticates with [PAM](https://en.wikipedia.org/wiki/Linux_PAM).
Claude wrote the bindings for the latter two libraries.

## Usage

```
A simple Wayland screenlocker

  wlock

=== flags ===

  [-bg COLOR]                . background color
  [-failure-fg COLOR]        . foreground color
  [-fg COLOR]                . foreground color
  [-fingerprint-service SERVICE]
                             . enable fingerprint via this PAM service (e.g.
wlock-fingerprint)
  [-font FONT]               . font face
  [-pam-service SERVICE]     . PAM service name (default: wlock)
  [-prompt STRING]           . prompt
  [-verifying-fg COLOR]      . foreground color
  [-build-info]              . print info about this build and exit
  [-version]                 . print the version of this build and exit
  [-help], -?                . print this help text and exit
```

## Requirements

- A compositor implementing `ext-session-lock-v1` (e.g. [sway](https://swaywm.org)).
- System libraries: `libpam`, `libxkbcommon`, and `cairo`.
  For fingerprint: `fprintd`, `pam_fprintd`, and an enrolled reader.
- OCaml (>= 5.0) with opam packages:
  `core core_unix cairo2 ctypes ctypes-foreign eio_main wayland`.

```shell
$ opam install core core_unix cairo2 ctypes-foreign eio_main wayland
```

## Build

```shell
$ dune build
```

The binary is located at `_build/default/bin/wlock.exe`.

## Install the PAM config

`wlock` authenticates against the `wlock` PAM service, so it needs a config in `/etc/pam.d`.

```shell
$ sudo install -m 644 pam.d/wlock /etc/pam.d/wlock
```

For fingerprint, also install its service and enroll a finger:

```shell
$ sudo install -m 644 pam.d/wlock-fingerprint /etc/pam.d/wlock-fingerprint
$ fprintd-enroll
```

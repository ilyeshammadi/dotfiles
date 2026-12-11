#!/bin/sh
# shortcut: reruns only when this file changes; after a theme update run `bat cache --build` by hand.
command -v bat >/dev/null && bat cache --build

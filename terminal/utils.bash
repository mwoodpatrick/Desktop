#!/usr/bin/env bash
# Launch a terminal using the root wayland  server

function terminal::start {
  $WSL_DT_TERMINAL &
}

case "$WSL_DT_ACTION" in
start)
  terminal::start
  ;;
esac

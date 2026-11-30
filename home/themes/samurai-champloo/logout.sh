#!/usr/bin/env bash
set -u

"$3" --signal=TERM --kill-after=1s 6s "$1" --no-duplicate --path "$2" || :
if loginctl terminate-session "${XDG_SESSION_ID:-}"; then
  exit 0
fi
exec hyprctl dispatch exit

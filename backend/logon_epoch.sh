#!/bin/bash
# Print this user's real login/session start as a Unix timestamp.
# Falls back to the user's oldest active session when XDG_SESSION_ID is unset.
set -u

id="${XDG_SESSION_ID:-}"
if [[ -z $id ]]; then
  id=$(loginctl list-sessions --no-legend 2>/dev/null \
    | awk -v u="${USER:-$(id -un)}" '$3 == u { print $1; exit }')
fi
if [[ -n $id ]]; then
  stamp=$(loginctl show-session "$id" -p Timestamp --value 2>/dev/null)
  if [[ -n $stamp ]]; then
    epoch=$(date -d "$stamp" +%s 2>/dev/null)
    [[ -n $epoch ]] && { printf '%s\n' "$epoch"; exit 0; }
  fi
fi
# Last resort: the time the session leader (systemd --user) was started.
pid=$(pgrep -u "${USER:-$(id -un)}" -f 'systemd --user' | head -n1)
if [[ -n $pid ]]; then
  printf '%s\n' "$(( $(date +%s) - $(ps -o etimes= -p "$pid" | tr -d ' ') ))"
  exit 0
fi
exit 1

#!/usr/bin/env bash
# One display (RECOVER_DISPLAY in .env) stays black after standby behind the WD19 dock (MST/DSC); an off/on brings it back.
source "$HOME/.config/hypr/.env" 2>/dev/null || exit 0
name="DISPLAY_$RECOVER_DISPLAY"
description=${!name}
[ -n "$description" ] || exit 0

# Resume from suspend and idle can both trigger this: run once
exec 9>"$XDG_RUNTIME_DIR/recover-display.lock"
flock -n 9 || exit 0

sleep 4 # let both dock screens finish waking
output=$(hyprctl monitors -j | jq -r --arg d "$description" '.[] | select(.description == $d) | .name')
[ -n "$output" ] || exit 0

hyprctl dispatch "hl.dsp.dpms({ action = \"off\", monitor = \"$output\" })"
sleep 3
hyprctl dispatch "hl.dsp.dpms({ action = \"on\", monitor = \"$output\" })"

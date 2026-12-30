#!/usr/bin/env bash
# Displays marked "recover_after_standby" in displays.json stay black after standby behind the WD19 dock (MST/DSC);
# an off/on brings them back.
descriptions=$(jq '[.[].displays[] | select(.recover_after_standby) | .description]' "$HOME/.config/hypr/displays.json") || exit 0
[ "$descriptions" != "[]" ] || exit 0

# Resume from suspend and idle can both trigger this: run once
exec 9>"$XDG_RUNTIME_DIR/recover-display.lock"
flock -n 9 || exit 0

sleep 4 # let both dock screens finish waking
hyprctl monitors -j | jq -r --argjson d "$descriptions" '.[] | select(IN(.description; $d[])) | .name' | while read -r output; do
    hyprctl dispatch "hl.dsp.dpms({ action = \"off\", monitor = \"$output\" })"
    sleep 3
    hyprctl dispatch "hl.dsp.dpms({ action = \"on\", monitor = \"$output\" })"
done

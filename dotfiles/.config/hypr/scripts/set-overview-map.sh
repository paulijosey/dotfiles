#!/usr/bin/env bash
# Set the first workspace per monitor ID for the Super+Tab overview, e.g. "[0,20,10]". Called by displays.lua.
config="$HOME/.config/quickshell/overview/config.json"
new=$(jq --argjson map "$1" '.overview.workspaceMap = $map' "$config") || exit 1
[ "$new" = "$(jq . "$config")" ] || printf '%s\n' "$new" > "$config"

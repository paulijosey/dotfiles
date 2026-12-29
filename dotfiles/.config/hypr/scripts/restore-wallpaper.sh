#!/usr/bin/env bash
# awww remembers wallpapers by monitor name, and docks rename monitors on a replug.
# Set the current wallpaper on monitors that only show a plain color.
image=$(cat "$HOME/.cache/ml4w/hyprland-dotfiles/current_wallpaper") || exit 1
blank=$(awww query | sed -n 's/^[^:]*: \([^:]*\): .*displaying: color:.*/\1/p' | paste -sd,)
[ -n "$blank" ] && awww img "$image" --outputs "$blank" --transition-type fade --transition-duration 1
exit 0

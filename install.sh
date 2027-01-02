#!/usr/bin/env bash
# Set up this desktop on an Arch-based machine: packages, dotfiles, wallpaper and login screen.
set -euo pipefail

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
installer_version=0.3.1

[ "$EUID" -ne 0 ] || { echo "Run this as your normal user, not root." >&2; exit 1; }
command -v pacman >/dev/null || { echo "This script supports Arch-based systems only." >&2; exit 1; }

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

echo ":: Installing packages"
# The status bar reads the volume from PipeWire; pacman asks before replacing PulseAudio.
# libpulse provides pactl for the volume keys. kwallet-pam unlocks the saved app logins at login.
sudo pacman -Syu --needed base-devel git make curl jq python gum hyprland libpulse playerctl rofi-emoji \
    pipewire-pulse pipewire-alsa wireplumber kwallet kwallet-pam nextcloud-client feishin signal-desktop \
    docker docker-compose docker-buildx liquidctl

aur=$(command -v yay || command -v paru || true)
if [ -z "$aur" ]; then
    git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$work/yay-bin"
    (cd "$work/yay-bin" && makepkg -si)
    aur=yay
fi
"$aur" -S --needed brave-bin slack-desktop hyprmod wlrctl

echo ":: Setting up Docker"
sudo systemctl enable docker.service
# Members of the docker group can use docker without sudo, which is equivalent to root access
sudo usermod -aG docker "$USER"

echo ":: Installing the dotfiles"
git clone --depth 1 --branch "$installer_version" -c advice.detachedHead=false \
    https://github.com/mylinuxforwork/ml4w-dotfiles-installer.git "$work/installer"
make -C "$work/installer" install
export PATH="$HOME/.local/bin:$PATH"
# Install from this clone instead of downloading the repository again
jq --arg repo "$repo" '.source = $repo | del(.tag)' "$repo/hyprland-dotfiles-stable.dotinst" > "$work/setup.dotinst"
ml4w-dotfiles-installer --install "$work/setup.dotinst"
[ -e "$HOME/.config/hypr/displays.lua" ] || { echo "The dotfiles were not installed." >&2; exit 1; }

wallpaper_cache="$HOME/.cache/ml4w/hyprland-dotfiles/current_wallpaper"
if [ ! -f "$wallpaper_cache" ]; then
    mkdir -p "$(dirname "$wallpaper_cache")"
    echo "$HOME/.config/ml4w/wallpapers/fall-echo-tries.png" > "$wallpaper_cache"
fi

if [ -t 0 ]; then
    echo ":: Setting up the login screen"
    "$HOME/.config/ml4w/scripts/ml4w-install-sddm"
fi

echo
echo ":: Done. Reboot and choose \"Hyprland\" (not \"uwsm-managed\") on the login screen."

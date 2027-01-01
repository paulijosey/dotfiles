# ML4W OS - Dotfiles for Hyprland

An advanced configuration of Hyprland for Arch Linux based distributions (CachyOS), Fedora, Ubuntu and openSuse Tumbleweed. 

Full featured desktop environment based on the dynamic tiling window manager Hyprland with adaptive material color themes based on the selected wallpaper for all components. Including a comprehensive selection of apps with the ability to customize the configuration to your personal needs.

<img width="2560" height="1440" alt="image" src="https://ml4w.com/os/screen-2171.jpg" />

## About this fork

This is [ML4W OS](https://github.com/mylinuxforwork/dotfiles) 2.17.1 with my own shortcuts, per-display
workspaces, a slimmer status bar and smaller gaps.

## Install on a new machine

### 1. Install Arch Linux

Skip this if Arch or CachyOS is already running with a normal user that can use `sudo`.

Boot the [Arch ISO](https://archlinux.org/download/), connect to the internet (`iwctl` for Wi-Fi) and run `archinstall`.
Set the disk, language and time zone as you like, and choose:

- **Profile:** Minimal. The script below installs the desktop.
- **User account:** a normal user with `sudo` rights.
- **Network:** NetworkManager, which the status bar's network panel needs.

Reboot and log in on the text console. For Wi-Fi, run `nmtui` to connect.

### 2. Run the install script

Run it as your normal user, not as root:

```sh
sudo pacman -Syu --needed git
git clone --depth 1 https://github.com/paulijosey/dotfiles.git
./dotfiles/install.sh
```

If you have a `displays.json` from another machine, copy it to `dotfiles/dotfiles/.config/hypr/` before the last command.
It holds the monitor layouts, which include serial numbers, so it isn't in git. Without it, set up the displays in step 4.

The script:

1. updates the system and installs Hyprland, PipeWire, KWallet, Docker, HyprMod, Brave, Slack, Signal, Nextcloud and
   Feishin. If pacman asks to replace PulseAudio with PipeWire, answer **Yes**.
2. starts Docker at boot and adds your user to the `docker` group, which gives it root-equivalent access.
3. installs the dotfiles and the ML4W packages. Answer **Yes** when it asks. Existing configs are backed up to
   `~/.mydotfiles/backups/`.
4. sets the wallpaper and the SDDM login screen. Answer **Yes** to installing and activating SDDM and its theme.

If it stops with an error, fix the cause and run it again.

### 3. Log in

Reboot and choose **Hyprland** on the login screen, not the "uwsm-managed" entry.

If you are asked to create a wallet for saved passwords, name it `kdewallet`, choose **Blowfish** and use **your login
password**. Only then does it unlock by itself at login.

### 4. Set up the machine

- **Accounts:** sign in to Nextcloud, Brave, Slack, Signal and Feishin.
- **Displays:** open the sidebar and click **Displays**. Arrange the connected monitors, give the layout a name such as
  `work` or `home`, then **Try** and **Save**. This adds it to `~/.config/hypr/displays.json`, which can also be edited by
  hand (see `displays.example.json`; run `hyprctl reload` afterwards). The layout with the most connected monitors is
  used. Monitors that aren't listed get the lowest free number. Don't use `nwg-displays`: it overwrites `monitors.lua`.
- **Black screen after standby:** set **After standby** to **Restart display** for a monitor that stays black. It is then
  turned off and on again, as a workaround for a monitor behind a WD19 dock.
- **`startx` in the shell profile:** if the profile starts X on tty1, remove that line. Otherwise it can start instead
  of Hyprland when you log in through SDDM.

### What isn't included

- Accounts, app data, file manager bookmarks, the shell profile and `displays.json`.
- Colours: they are generated from the wallpaper at login.
- Exact package versions: Arch always installs the latest ones, and the ML4W helper apps (dock, overview, power menu,
  launcher) come from their own repositories.

### Update

Push config changes to `main`, then run `git pull` and `./install.sh` again. ML4W asks which existing settings to
keep: unselect the ones that should come from this repository.

To move to a newer ML4W release, first revert the commit "Pin ML4W to 2.17.1", then merge the release tag from
`https://github.com/mylinuxforwork/dotfiles.git`. Without the revert, git skips some of the ML4W changes.

Don't use the ML4W install commands from ml4w.com on this setup, because they replace these files with the originals.

## Shortcuts

| Keys | Action |
|---|---|
| `Super+Space` | app launcher |
| `Super+Shift+Q` | power menu (lock, suspend, log out, reboot, shut down) |
| `Super+J` / `K` | next / previous window |
| `Super+Shift+J` / `K` | next / previous layout |
| `Super+H` / `L` | previous / next workspace on this display (also `Super+Ctrl+Left` / `Right`, or a 3-finger swipe) |
| `Super+1` to `0` | workspace 1 to 10 on this display |
| `Super+Shift+1` to `0` | move window to workspace 1 to 10 on this display |
| `Super+Ctrl+H` / `L` | move window to the previous / next workspace |
| `Super+Shift+H` / `L` | focus the display on the left / right |
| `Super+Shift+Left` / `Right` | move window to the display on the left / right |
| `Super+Alt+H` / `L` | make window narrower / wider |
| `Alt+J` / `K` | scroll down / up under the mouse pointer; hold to keep scrolling |

`Super+Ctrl+K` shows all of them.

## Where things are

| File in `dotfiles/.config` | What it does |
|---|---|
| `hypr/custom.lua` | shortcuts, apps started at login and their displays, gaps, volume keys |
| `hypr/displays.lua` | workspaces per display (`2-1` = display 2, workspace 1), restored after a replug |
| `quickshell/DisplaysApp/DisplaysWindow.qml` | window for arranging displays; saves to `displays.json` |
| `hypr/displays.json` | monitor layouts per place, not in git; `displays.example.json` is the template |
| `hypr/gestures.lua` | touchpad gestures |
| `hypr/scripts/restore-wallpaper.sh` | sets the wallpaper on displays that come back blank |
| `ml4w-statusbar/config.json` | status bar height |
| `quickshell/StatusbarApp/WorkspacesModule.qml` | workspace names in the status bar |
| `ml4w/scripts/claude-usage` | Claude limits and token use in the status bar; hidden without Claude Code |
| `quickshell/SidebarApp/FanLights.qml` | fan LED mode in the sidebar (System); hidden without `~/.scripts/paul-fan-led` |
| `ml4w/scripts/fan-lights` | sets the fan LED mode; "Wallpaper" follows the wallpaper's colors |
| `quickshell/StatusbarApp/Messengers.qml` | unread Signal and Slack messages in the status bar |
| `quickshell/StatusbarApp/MusicPanel.qml` | current song, cover and playback buttons, for any music player or browser |
| `quickshell/StatusbarApp/NextcloudPanel.qml` | Nextcloud folders, their sync state and a "Sync now" button |
| `quickshell/StatusbarApp/NetworkPanel.qml` | Wi-Fi, Ethernet and VPN controls in the status bar |
| `quickshell/StatusbarApp/MemoryPanel.qml` | RAM, swap and disk usage in the status bar |

The original documentation is at <https://ml4w.com/os/>.

## Special Thanks

I want to say thank you to all contributors of the ML4W OS and all other Developers who are creating awesome configurations for our favorite Tiling Window Manager Hyprland. Your support, the testing of every version and all your valuable Pull Requests with improvements and bug fixes have repeatedly improved the overall project and increased its relevance and quality.

Special Thanks do to...

https://github.com/Affanmm for the great and professional ML4W Logo Design and much more.
https://github.com/harilvfs for supporting me in creating the new Wiki https://ml4w.com/os/
https://github.com/dwilliam62 for all your support and testings since the start of the Project
and so many more...

<img width="2560" height="1440" alt="image" src="https://ml4w.com/os/screen-217-2.jpg" />

## Inspirations

The following projects have inspired me:

- https://github.com/JaKooLit/Hyprland-Dots
- https://github.com/prasanthrangan/hyprdots
- https://github.com/sudo-harun/dotfiles
- https://github.com/dianaw353/hyprland-configuration-rootfs
- https://www.youtube.com/@saneAspect

and many more...

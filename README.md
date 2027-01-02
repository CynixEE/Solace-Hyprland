<div align="center">

<img src="previews/solace-title.png" alt="Solace ASCII Art" width="600">

**★ Lightweight · Blazing Fast · High-End Feel ★**

<a href="https://hypr.land">
  <img src="assets/badges/hyprland.svg" alt="Hyprland">
</a>
<a href="https://archlinux.org/">
  <img src="assets/badges/arch-linux.svg" alt="Arch Linux">
</a>
<a href="LICENSE">
  <img src="assets/badges/mit-license.svg" alt="MIT License">
</a>

<br>

<a href="https://github.com/CynixEE/Solace-Hyprland">
  <img src="assets/badges/low-end.svg" alt="Built for Low-End PCs">
</a>
<a href="https://github.com/CynixEE/Solace-Hyprland">
  <img src="assets/badges/tested.svg" alt="Tested on 6 GB RAM">
</a>

<br>

<a href="https://github.com/CynixEE/Solace-Hyprland">
  <img src="assets/badges/repo-size.svg" alt="Repo Size">
</a>
<a href="https://github.com/CynixEE/Solace-Hyprland/commits/main">
  <img src="assets/badges/last-commit.svg" alt="Last Commit">
</a>
<a href="https://github.com/CynixEE/Solace-Hyprland/stargazers">
  <img src="assets/badges/stars.svg" alt="Stars">
</a>

<br>

<img src="previews/banner.png" alt="Solace — Lightweight, Blazing Fast, High-End Feel" width="100%">

</div>

<a name="about-solace"></a>
<div align="center">
  <img src="assets/headings/about-solace.svg?v=2" alt="About Solace">
</div>

**Solace** is a minimal Hyprland rice built for low-end hardware. No blur, no shadows, no bloat — just a clean Catppuccin-inspired palette, soft periwinkle-to-peach accents that follow your wallpaper, and a setup that stays responsive on a 15-year-old machine.

Created by [CynixEE](https://github.com/CynixEE), with help from [Claude](https://claude.ai) and [OpenCode](https://opencode.ai).

> [!IMPORTANT]
> **Built for low-end PCs.** Solace is tuned for older hardware and tested on:
>
> - **CPU:** Intel Pentium G2020
> - **RAM:** 6 GB
> - **VRAM:** 128 MB
> - **Age:** 15 years old

<a name="why-it-stays-light"></a>
<div align="center">
  <img src="assets/headings/why-it-stays-light.svg?v=2" alt="Why It Stays Light">
</div>

- **Blur and shadows are disabled** in Hyprland
- **Fast, simple animation curves** keep the compositor snappy
- **Game Mode** (`Super + G`) is a one-key toggle: it switches to the performance power profile, turns off animations, gaps and rounding, and stops Waybar, hyprpaper, hypridle and the clipboard watchers. Press it again to bring everything back
- **Wallpaper-matched colors** — each wallpaper's dominant accent is extracted once, cached, and applied across the desktop
- **Lightweight stack** — Waybar, Rofi, Kitty, Fish, Neovim, Mako, hyprpaper, hypridle and hyprlock
- **No extra eye candy** running in the background

<a name="showcase"></a>
<div align="center">
  <img src="assets/headings/showcase.svg?v=2" alt="Showcase">
</div>

<table>
  <tr>
    <td width="50%" align="center">
      <img src="previews/change-wallpaper.png" alt="Solace wallpaper picker" style="border-radius: 12px; width: 100%; height: auto;">
      <br><sub><b>Wallpaper Picker</b> — browse wallpapers with live previews</sub>
    </td>
    <td width="50%" align="center">
      <img src="previews/rofi-apps-launcher.png" alt="Solace Rofi application launcher" style="border-radius: 12px; width: 100%; height: auto;">
      <br><sub><b>App Launcher</b> — a clean, searchable Rofi menu</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="previews/terminal.png" alt="Solace Kitty terminal" style="border-radius: 12px; width: 100%; height: auto;">
      <br><sub><b>Terminal</b> — Kitty and Fish with a custom Solace greeting</sub>
    </td>
    <td width="50%" align="center">
      <img src="previews/btop.png" alt="Solace btop system monitor" style="border-radius: 12px; width: 100%; height: auto;">
      <br><sub><b>System Monitor</b> — btop keeping an eye on the old hardware</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="previews/gtk-app.png" alt="Solace GTK file manager" style="border-radius: 12px; width: 100%; height: auto;">
      <br><sub><b>GTK Apps</b> — dark, cohesive file management</sub>
    </td>
    <td width="50%" align="center">
      <img src="previews/power-menu.png" alt="Solace power menu" style="border-radius: 12px; width: 100%; height: auto;">
      <br><sub><b>Power Menu</b> — lock, log out, reboot or shut down</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="previews/nvim.png" alt="Solace Neovim editor" style="border-radius: 12px; width: 100%; height: auto;">
      <br><sub><b>Neovim</b> — transparent editor colored from your wallpaper</sub>
    </td>
    <td width="50%" align="center">
      <img src="previews/gamemode-on.png" alt="Solace Game Mode enabled" style="border-radius: 12px; width: 100%; height: auto;">
      <br><sub><b>Game Mode</b> — no bar, no gaps, no animations; maximum performance</sub>
    </td>
  </tr>
</table>

<a name="stack"></a>
<div align="center">
  <img src="assets/headings/stack.svg?v=2" alt="Stack">
</div>

| Component | Role |
| --- | --- |
| **Hyprland** | Wayland compositor |
| **Waybar** | Top bar with workspaces, clock, CPU, RAM, volume, network and tray |
| **Rofi** | App launcher, clipboard history, wallpaper picker and power/lock menus |
| **Kitty** | Terminal with Fish, a translucent background and JetBrainsMono Nerd Font |
| **Fish + Starship** | Shell and wallpaper-colored prompt |
| **Fastfetch** | System info greeting in new terminals |
| **Neovim** | Transparent editor with a wallpaper-matched theme |
| **btop** | Terminal system monitor |
| **Mako** | Desktop notifications, including the volume popup |
| **hyprpaper** | Wallpaper management |
| **hypridle** | Locks the screen and turns off the display after 60 minutes |
| **hyprlock** | Lock screen using the wallpaper and Waybar accent color |
| **grim + slurp** | Full and region screenshots, saved and copied to clipboard |
| **cliphist + wl-clipboard** | Clipboard history for text and images |
| **Matugen** | Regenerates app colors from the wallpaper's dominant accent |
| **ImageMagick** | Extracts wallpaper colors and builds picker thumbnails |
| **qt5ct / qt6ct** | Qt application theming |
| **SDDM + Sugar Candy** | Themed login screen with the Solace banner |

<a name="keybinds"></a>
<div align="center">
  <img src="assets/headings/keybinds.svg?v=2" alt="Keybinds">
</div>

Keybinds are defined in [`.config/hypr/hyprland.lua`](.config/hypr/hyprland.lua).

| Shortcut | Action |
| --- | --- |
| `Super + Return` | Open the app launcher |
| `Super + T` | Open Kitty |
| `Super + E` | Open Thunar |
| `Super + B` | Open Browser [Brave] |
| `Super + W` | Open the wallpaper picker |
| `Super + Shift + W` | Pick a random wallpaper |
| `Super + C` | Open clipboard history |
| `Super + Shift + C` | Clear clipboard history |
| `Print` | Take a screenshot |
| `Super + Shift + S` | Take a region screenshot |
| `Super + L` | Lock the screen |
| `Super + Escape` | Open the power menu |
| `Super + G` | Toggle Game Mode on/off |
| `Super + Q` | Close the focused window |
| `Super + F` | Toggle fullscreen |
| `Super + V` | Toggle floating |
| `Super + M` | Exit Hyprland |
| `Super + Arrow keys` | Focus the window in that direction |
| `Super + &` … `ç` | Switch to workspace 1–9 (AZERTY number row) |
| `Super + Shift + &` … `ç` | Move the focused window to workspace 1–9 |
| `Super + Left drag` | Move a window |
| `Super + Right drag` | Resize a window |
| `Volume Up / Down / Mute` | Adjust or mute volume with a popup |

> [!NOTE]
> The default keyboard layout is **French AZERTY (`fr`)**. Change `kb_layout` in `hyprland.lua` if you use a different layout.

<a name="whats-inside"></a>
<div align="center">
  <img src="assets/headings/whats-inside.svg?v=2" alt="What's Inside">
</div>

```text
.config/      Hyprland, Kitty, Fish, Starship, Fastfetch, Neovim, btop,
              Rofi, Waybar, Mako, Matugen and Qt configs
assets/       Custom SVG badges and animated section headings
previews/     Screenshots and the Solace banner
scripts/      Badge and heading generators
sddm/         SDDM Sugar Candy theme and Solace login backgrounds
wallpapers/   21 wallpapers included with the rice
install.sh    Guided installer for Arch Linux
uninstall.sh  Safe uninstaller with backups and restore
```

<a name="installation"></a>
<div align="center">
  <img src="assets/headings/installation.svg?v=2" alt="Installation">
</div>

> [!NOTE]
> Solace targets Arch Linux. The installer handles packages, configs, wallpapers, fonts and optional SDDM/Brave setup. Use the manual steps if you only want to copy the configs yourself.

<details open>
<summary><img src="assets/headings/install-script.svg?v=2" alt="Install script" height="28"></summary>

Run from the repository root as your normal user:

```bash
git clone https://github.com/CynixEE/Solace-Hyprland.git
cd Solace-Hyprland
./install.sh
```

The guided installer backs up existing configs to `~/.local/state/solace/backups`, asks about keyboard layout, SDDM and Brave, installs the packages, deploys the configs and wallpapers, and offers a reboot.

Useful flags: `--dry-run` (`-n`), `--yes` (`-y`), `--skip-packages`, `--skip-sddm`, `--no-intro`, `--fast` and `--no-color`. See `./install.sh --help` for everything.

</details>

<details>
<summary><img src="assets/headings/manual-installation.svg?v=2" alt="Manual installation" height="28"></summary>

1. Install Hyprland and the tools from the [Stack](#stack) — on Arch, the usual packages are `hyprland`, `waybar`, `rofi`, `kitty`, `fish`, `starship`, `fastfetch`, `neovim`, `btop`, `mako`, `hyprpaper`, `hypridle`, `hyprlock`, `hyprpolkitagent`, `cliphist`, `wl-clipboard`, `grim`, `slurp`, `imagemagick`, `matugen`, `power-profiles-daemon`, `wireplumber`, `qt5ct`, `qt6ct`, `thunar`, `brave`, `ttf-jetbrains-mono-nerd` and `papirus-icon-theme`.
2. Clone the repository and copy the configs:

   ```bash
   git clone https://github.com/CynixEE/Solace-Hyprland.git
   cd Solace-Hyprland
   cp -r .config/* ~/.config/
   chmod +x ~/.config/hypr/*.sh
   mkdir -p ~/Pictures/wallpapers
   cp -r wallpapers/* ~/Pictures/wallpapers/
   ```
3. Optionally install the login theme:

   ```bash
   sudo cp -r sddm/sugar-candy /usr/share/sddm/themes/
   sudo cp sddm/sddm.conf /etc/sddm.conf
   ```
4. Reload Hyprland (or reboot), then pick a wallpaper with `Super + W` to generate the wallpaper-matched colors for the first time:

   ```bash
   hyprctl reload
   ```

> [!NOTE]
> The wallpaper scripts read from `~/Pictures/wallpapers` and screenshots are saved to `~/Pictures/Screenshots`. The default layout is French AZERTY (`fr`); change `kb_layout` in `hyprland.lua` if needed. The UI expects the JetBrainsMono Nerd Font and Papirus-Dark icon theme.

</details>

<details>
<summary><img src="assets/headings/uninstall.svg?v=2" alt="Uninstall" height="28"></summary>

Run the uninstaller from the repository root:

```bash
./uninstall.sh
```

It backs up your current Solace config targets first, then removes the Solace configs, wallpapers copied from the repo and the SDDM theme/config, and can restore the pre-install backup saved by `install.sh`. Packages are kept unless you pass `--purge`.

Useful flags: `--dry-run` (`-n`), `--yes` (`-y`), `--purge`, `--keep-sddm`, `--keep-wallpapers` and `--no-restore`. See `./uninstall.sh --help` for everything.

</details>

<a name="credits"></a>
<div align="center">
  <img src="assets/headings/credits.svg?v=2" alt="Credits &amp; Inspiration">
</div>

- Created by [CynixEE](https://github.com/CynixEE)
- Built with help from [Claude](https://claude.ai) and [OpenCode](https://opencode.ai)
- README layout inspired by [HyprLuna](https://github.com/sam0uly/HyprLuna) by [@sam0uly](https://github.com/sam0uly)
- Sugar Candy SDDM theme by [Marian Arlt](https://github.com/marianarlt)
- Built on [Hyprland](https://hypr.land) and the open-source tools listed in the stack

<a name="license"></a>
<div align="center">
  <img src="assets/headings/license.svg?v=2" alt="License">
</div>

This project is licensed under the [MIT License](LICENSE).

Copyright © 2026 [CynixEE](https://github.com/CynixEE)

<div align="center">

<br>

<img src="assets/badges/made-with-love.svg" alt="Made with love">
<img src="assets/badges/powered-by.svg" alt="Powered by Hyprland">

<br><br>

<i>Less bloat. More flow. Welcome to Solace.</i>

</div>

<div align="center">

<img src="previews/solace-title.png" alt="Solace ASCII Art" width="500">

**★ Lightweight · Blazing Fast · High-End Feel ★**

<a href="https://hypr.land">
  <img src="https://img.shields.io/badge/Hyprland-89B4FA?style=for-the-badge&logo=hyprland&logoColor=FFFFFF&labelColor=1E1E2E" alt="Hyprland">
</a>
<a href="https://archlinux.org/">
  <img src="https://img.shields.io/badge/Arch_Linux-89DCEB?style=for-the-badge&logo=arch-linux&logoColor=FFFFFF&labelColor=1E1E2E" alt="Arch Linux">
</a>
<a href="LICENSE">
  <img src="https://img.shields.io/badge/License-MIT-FAB387?style=for-the-badge&logo=opensourceinitiative&logoColor=FAB387&labelColor=1E1E2E" alt="MIT License">
</a>

<br>

<a href="https://github.com/CynixEE/Solace-Hyprland">
  <img src="https://img.shields.io/badge/Built_for-Low--End_PCs-CBA6F7?style=for-the-badge&logo=intel&logoColor=CBA6F7&labelColor=1E1E2E" alt="Built for Low-End PCs">
</a>
<a href="https://github.com/CynixEE/Solace-Hyprland">
  <img src="https://img.shields.io/badge/Tested_on-6_GB_RAM-F5C2E7?style=for-the-badge&logo=githubactions&logoColor=F5C2E7&labelColor=1E1E2E" alt="Tested on 6 GB RAM">
</a>

<br>

<a href="https://github.com/CynixEE/Solace-Hyprland">
  <img src="https://img.shields.io/github/repo-size/CynixEE/Solace-Hyprland?style=for-the-badge&logo=github&color=F9E2AF&labelColor=1E1E2E&label=Repo%20Size" alt="Repo Size">
</a>
<a href="https://github.com/CynixEE/Solace-Hyprland/commits/main">
  <img src="https://img.shields.io/github/last-commit/CynixEE/Solace-Hyprland?style=for-the-badge&logo=git&color=F38BA8&labelColor=1E1E2E" alt="Last Commit">
</a>
<a href="https://github.com/CynixEE/Solace-Hyprland/stargazers">
  <img src="https://img.shields.io/github/stars/CynixEE/Solace-Hyprland?style=for-the-badge&logo=starship&logoColor=CBA6F7&color=CBA6F7&labelColor=1E1E2E" alt="Stars">
</a>

<br><br>

<img src="previews/banner.png" alt="Solace — Lightweight, Blazing Fast, High-End Feel" width="100%">

</div>

## About Solace

**Solace** is a minimal Hyprland rice built for low-end hardware. No blur, no shadows, no bloat — just a clean Catppuccin-inspired palette, soft periwinkle-to-peach accents, and a setup that stays responsive on a 15-year-old machine.

> [!IMPORTANT]
> **Built for low-end PCs.** Solace is tuned for older hardware and tested on:
>
> - **CPU:** Intel Pentium G2020
> - **RAM:** 6 GB
> - **VRAM:** 128 MB
> - **Age:** 15 years old

### Why it stays light

- **Blur and shadows are disabled** in Hyprland
- **Fast, simple animation curves** keep the compositor snappy
- **Game Mode** (`Super + G`) disables animations and hides Waybar; `Super + Shift + G` restores everything
- **Lightweight stack** — Waybar, Rofi, Kitty, Mako, hyprpaper and hypridle
- **No extra eye candy** running in the background

## Showcase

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
</table>

## Stack

| Component | Role |
| --- | --- |
| **Hyprland** | Wayland compositor |
| **Waybar** | Top bar with workspaces, clock, CPU, RAM, volume and network |
| **Rofi** | App launcher, wallpaper picker and menus |
| **Kitty** | Terminal |
| **Mako** | Desktop notifications |
| **hyprpaper** | Wallpaper management |
| **hypridle** | Idle management |
| **cliphist + wl-clipboard** | Clipboard history for text and images |
| **Matugen** | Wallpaper-based color generation |
| **qt5ct / qt6ct** | Qt application theming |
| **SDDM + Sugar Candy** | Themed login screen with the Solace banner |

## Keybinds

Keybinds are defined in [`.config/hypr/hyprland.lua`](.config/hypr/hyprland.lua).

| Shortcut | Action |
| --- | --- |
| `Super + Return` | Open the app launcher |
| `Super + T` | Open Kitty |
| `Super + E` | Open Thunar |
| `Super + B` | Open Brave |
| `Super + W` | Open the wallpaper picker |
| `Super + Shift + W` | Pick a random wallpaper |
| `Super + C` | Open clipboard history |
| `Super + Shift + C` | Clear clipboard history |
| `Print` | Take a screenshot |
| `Super + Shift + S` | Take a region screenshot |
| `Super + L` | Lock the screen |
| `Super + Escape` | Open the power menu |
| `Super + G` | Toggle Game Mode on |
| `Super + Shift + G` | Turn Game Mode off |
| `Super + Q` | Close the focused window |
| `Super + F` | Toggle fullscreen |
| `Super + V` | Toggle floating |
| `Super + M` | Exit Hyprland |

> [!NOTE]
> The default keyboard layout is **French AZERTY (`fr`)**. Change `kb_layout` in `hyprland.lua` if you use a different layout.

## What's inside

```text
.config/     Hyprland, Kitty, Rofi, Waybar, Mako, Matugen and Qt configs
previews/    Screenshots and the Solace banner
sddm/        SDDM Sugar Candy theme and Solace login backgrounds
wallpapers/  21 wallpapers included with the rice
```

## Installation

> [!WARNING]
> Solace is not a one-command install yet. The core configs, wallpapers and SDDM theme are included, but helper scripts referenced in `hyprland.lua` (`wallmenu.sh`, `random.sh`, `shot.sh`, `lock.sh`, `power.sh`) still need to be added before every keybind works out of the box.

1. Install Hyprland and the tools from the [Stack](#stack) — on Arch, the usual packages are `hyprland`, `waybar`, `rofi`, `kitty`, `mako`, `hyprpaper`, `hypridle`, `hyprpolkitagent`, `cliphist`, `wl-clipboard`, `qt5ct`, `qt6ct`, `thunar` and `brave`.
2. Clone the repository:

   ```bash
   git clone https://github.com/CynixEE/Solace-Hyprland.git
   cd Solace-Hyprland
   ```

3. Back up your current configs, then copy Solace's configs into place:

   ```bash
   cp -r .config/* ~/.config/
   ```

4. Add the helper scripts listed above to `~/.config/hypr/` and make them executable:

   ```bash
   chmod +x ~/.config/hypr/*.sh
   ```

5. Optionally install the login theme:

   ```bash
   sudo cp -r sddm/sugar-candy /usr/share/sddm/themes/
   sudo cp sddm/sddm.conf /etc/sddm.conf
   ```

6. Reload Hyprland (or reboot):

   ```bash
   hyprctl reload
   ```

## Credits & Inspiration

- README layout inspired by [HyprLuna](https://github.com/sam0uly/HyprLuna) by [@sam0uly](https://github.com/sam0uly)
- Sugar Candy SDDM theme by [Marian Arlt](https://github.com/marianarlt)
- Built on [Hyprland](https://hypr.land) and the open-source tools listed in the stack

## License

This project is licensed under the [MIT License](LICENSE).

Copyright © 2026 [CynixEE](https://github.com/CynixEE)

<div align="center">

<br>

<img src="https://img.shields.io/badge/Made_with-%E2%9D%A4%EF%B8%8F-F38BA8?style=for-the-badge&labelColor=1E1E2E" alt="Made with love">
<img src="https://img.shields.io/badge/Powered_by-Hyprland-89B4FA?style=for-the-badge&logo=hyprland&logoColor=89B4FA&labelColor=1E1E2E" alt="Powered by Hyprland">

<br><br>

<i>Less bloat. More flow. Welcome to Solace.</i>

</div>

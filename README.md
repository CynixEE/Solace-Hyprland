<img src="previews/solace-title.png" alt="Solace" width="440">

### A calm Hyprland rice built for old machines.

**★ Lightweight · Blazing Fast · High-End Feel ★**

<a href="https://hypr.land">
  <img src="https://img.shields.io/badge/Hyprland-89B4FA?style=flat-square&logo=hyprland&logoColor=89B4FA&labelColor=1E1E2E" alt="Hyprland">
</a>
<a href="https://archlinux.org/">
  <img src="https://img.shields.io/badge/Arch_Linux-89DCEB?style=flat-square&logo=arch-linux&logoColor=89DCEB&labelColor=1E1E2E" alt="Arch Linux">
</a>
<a href="LICENSE">
  <img src="https://img.shields.io/badge/License-MIT-FAB387?style=flat-square&logo=opensourceinitiative&logoColor=FAB387&labelColor=1E1E2E" alt="MIT License">
</a>
<a href="https://github.com/CynixEE/Solace-Hyprland">
  <img src="https://img.shields.io/badge/Built_for-Low--End_PCs-CBA6F7?style=flat-square&logo=intel&logoColor=CBA6F7&labelColor=1E1E2E" alt="Built for Low-End PCs">
</a>
<a href="https://github.com/CynixEE/Solace-Hyprland">
  <img src="https://img.shields.io/badge/Tested_on-6_GB_RAM-F5C2E7?style=flat-square&logo=githubactions&logoColor=F5C2E7&labelColor=1E1E2E" alt="Tested on 6 GB RAM">
</a>

<a href="https://github.com/CynixEE/Solace-Hyprland">
  <img src="https://img.shields.io/github/repo-size/CynixEE/Solace-Hyprland?style=flat-square&logo=github&color=F9E2AF&labelColor=1E1E2E&label=Repo%20Size" alt="Repo Size">
</a>
<a href="https://github.com/CynixEE/Solace-Hyprland/commits/main">
  <img src="https://img.shields.io/github/last-commit/CynixEE/Solace-Hyprland?style=flat-square&logo=git&color=F38BA8&labelColor=1E1E2E" alt="Last Commit">
</a>
<a href="https://github.com/CynixEE/Solace-Hyprland/stargazers">
  <img src="https://img.shields.io/github/stars/CynixEE/Solace-Hyprland?style=flat-square&logo=starship&logoColor=CBA6F7&color=CBA6F7&labelColor=1E1E2E" alt="Stars">
</a>

<img src="previews/banner.png" alt="Solace — Lightweight, Blazing Fast, High-End Feel" width="100%">

## 01 · The Idea

**Solace** is a minimal Hyprland rice built for low-end hardware. No blur, no shadows, no bloat — just a clean Catppuccin-inspired palette, soft periwinkle-to-peach accents, and a setup that stays responsive on a 15-year-old machine.

Built for low-end PCs and tested on:

| Hardware age | Processor | Memory | Graphics |
| :---: | :---: | :---: | :---: |
| **15 years old** | **Intel Pentium G2020** | **6 GB RAM** | **128 MB VRAM** |

**Why it stays light**

- **Blur and shadows are disabled** in Hyprland
- **Fast, simple animation curves** keep the compositor snappy
- **Game Mode** (`Super + G`) disables animations and hides Waybar; `Super + Shift + G` restores everything
- **Lightweight stack** — Waybar, Rofi, Kitty, Mako, hyprpaper and hypridle
- **No extra eye candy** running in the background

## 02 · A Look Around

<table>
  <tr>
    <td width="62%">
      <img src="previews/change-wallpaper.png" alt="Solace wallpaper picker" width="100%">
    </td>
    <td width="38%" valign="middle">
      <h3>Wallpaper Picker</h3>
      <p>Browse the bundled wallpapers with live previews and change the whole mood of the desktop in a couple of clicks.</p>
    </td>
  </tr>
  <tr>
    <td width="38%" valign="middle">
      <h3>App Launcher</h3>
      <p>A clean, searchable Rofi menu that keeps every app one keystroke away.</p>
    </td>
    <td width="62%">
      <img src="previews/rofi-apps-launcher.png" alt="Solace Rofi application launcher" width="100%">
    </td>
  </tr>
  <tr>
    <td width="62%">
      <img src="previews/terminal.png" alt="Solace Kitty terminal" width="100%">
    </td>
    <td width="38%" valign="middle">
      <h3>Terminal</h3>
      <p>Kitty and Fish with a custom Solace greeting and a palette that matches the rest of the desktop.</p>
    </td>
  </tr>
  <tr>
    <td width="38%" valign="middle">
      <h3>System Monitor</h3>
      <p>btop doing the numbers on the Pentium G2020 — CPU, memory, disk and processes at a glance.</p>
    </td>
    <td width="62%">
      <img src="previews/btop.png" alt="Solace btop system monitor" width="100%">
    </td>
  </tr>
  <tr>
    <td width="62%">
      <img src="previews/gtk-app.png" alt="Solace GTK file manager" width="100%">
    </td>
    <td width="38%" valign="middle">
      <h3>GTK Apps</h3>
      <p>Dark file management with Thunar that feels at home next to the rest of the rice.</p>
    </td>
  </tr>
  <tr>
    <td width="38%" valign="middle">
      <h3>Power Menu</h3>
      <p>Lock, log out, reboot or shut down from one small, focused menu.</p>
    </td>
    <td width="62%">
      <img src="previews/power-menu.png" alt="Solace power menu" width="100%">
    </td>
  </tr>
</table>

## 03 · Under the Hood

| Layer | Tools |
| --- | --- |
| **Compositor** | Hyprland |
| **Bar** | Waybar — workspaces, clock, CPU, RAM, volume and network |
| **Launcher & menus** | Rofi — app launcher, wallpaper picker and menus |
| **Terminal** | Kitty |
| **Notifications** | Mako |
| **Wallpapers & idle** | hyprpaper and hypridle |
| **Clipboard** | cliphist + wl-clipboard — history for text and images |
| **Colors** | Matugen — wallpaper-based color generation |
| **App theming** | qt5ct / qt6ct |
| **Login screen** | SDDM + Sugar Candy with the Solace banner |

## 04 · Controls

| Shortcut | Action | Shortcut | Action |
| --- | --- | --- | --- |
| `Super + Return` | App launcher | `Super + Q` | Close focused window |
| `Super + T` | Open Kitty | `Super + F` | Toggle fullscreen |
| `Super + E` | Open Thunar | `Super + V` | Toggle floating |
| `Super + B` | Open Brave | `Super + M` | Exit Hyprland |
| `Super + W` | Wallpaper picker | `Super + L` | Lock screen |
| `Super + Shift + W` | Random wallpaper | `Super + Escape` | Power menu |
| `Super + C` | Clipboard history | `Print` | Take a screenshot |
| `Super + Shift + C` | Clear clipboard | `Super + Shift + S` | Region screenshot |
| `Super + G` | Game Mode on | `Super + Shift + G` | Game Mode off |

> [!NOTE]
> Keybinds are defined in [`.config/hypr/hyprland.lua`](.config/hypr/hyprland.lua). The default keyboard layout is **French AZERTY (`fr`)** — change `kb_layout` there if you use a different layout.

## 05 · Getting Started

> [!WARNING]
> Solace is not a one-command install yet. The core configs, wallpapers and SDDM theme are included, but helper scripts referenced in `hyprland.lua` (`wallmenu.sh`, `random.sh`, `shot.sh`, `lock.sh`, `power.sh`) still need to be added before every keybind works out of the box.

1. Install Hyprland and the tools from [Under the Hood](#03--under-the-hood) — on Arch, the usual packages are `hyprland`, `waybar`, `rofi`, `kitty`, `mako`, `hyprpaper`, `hypridle`, `hyprpolkitagent`, `cliphist`, `wl-clipboard`, `qt5ct`, `qt6ct`, `thunar` and `brave`.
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

## 06 · Repository Map

```text
.config/     Hyprland, Kitty, Rofi, Waybar, Mako, Matugen and Qt configs
previews/    Screenshots and the Solace banner
sddm/        SDDM Sugar Candy theme and Solace login backgrounds
wallpapers/  21 wallpapers included with the rice
```

## 07 · Credits & License

- Sugar Candy SDDM theme by [Marian Arlt](https://github.com/marianarlt)
- Built on [Hyprland](https://hypr.land) and the open-source tools listed above

This project is licensed under the [MIT License](LICENSE).

Copyright © 2026 [CynixEE](https://github.com/CynixEE)

---

*Less bloat. More flow. Welcome to Solace.*

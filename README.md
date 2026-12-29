# ❄️ Hyprland Dotfiles

A customized Wayland desktop environment built on [Your Distro, e.g., Arch Linux], featuring [mention 1–2 highlights, e.g., dynamic wallpaper theming and a minimal Waybar].

![Desktop Showcase](path/to/screenshot.png)

## 🛠️ Components & Software

| Component | Software | Config Directory |
| :--- | :--- | :--- |
| **Window Manager** | Hyprland | `~/.config/hypr/` |
| **Status Bar** | Waybar | `~/.config/waybar/` |
| **App Launcher** | Fuzzel / Rofi / Wofi | `~/.config/fuzzel/` |
| **Terminal** | Kitty / Foot / Alacritty | `~/.config/kitty/` |
| **Notifications** | SwayNC / Dunst / Mako | `~/.config/swaync/` |
| **Wallpaper / Theme** | swww / hyprpaper + Matugen / Pywal | `~/.config/matugen/` |

## 🚀 Installation

### 1. Install Dependencies
\`\`\`bash
# Example for Arch Linux (adjust packages to match your setup)
sudo pacman -S hyprland waybar kitty fuzzel swaync swww
\`\`\`

### 2. Clone & Symlink
\`\`\`bash
git clone https://github.com ~/dotfiles
cd ~/dotfiles
# Copy or symlink configs (e.g., using GNU Stow)
stow hypr waybar kitty
\`\`\`

## ⌨️ Keybindings

*`SUPER` = Windows / Command key*

| Keybind | Action |
| :--- | :--- |
| `SUPER + Return` | Open Terminal |
| `SUPER + D` | Open App Launcher |
| `SUPER + Q` | Close Active Window |
| `SUPER + M` | Exit Hyprland |
| `SUPER + 1-9` | Switch Workspace |
| `SUPER + SHIFT + S` | Take Screenshot |

## 🎨 Credits & Inspiration
* [Hyprland Wiki](https://hyprland.org)
* [Link any dotfile repos you borrowed configs from]

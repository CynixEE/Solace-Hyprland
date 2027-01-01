-- Minimal rice, light enough for a Pentium G2020

local mod      = "SUPER"
local terminal = "kitty"
local menu     = "rofi -show drun"
local files    = "thunar"
local browser  = "brave"

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.on("hyprland.start", function()
  hl.exec_cmd("waybar")
  hl.exec_cmd("mako")
  hl.exec_cmd("systemctl --user start hyprpolkitagent")
  hl.exec_cmd("hyprpaper")
  hl.exec_cmd("hypridle")
  hl.exec_cmd("wl-paste --type text --watch cliphist store")
  hl.exec_cmd("wl-paste --type image --watch cliphist store")
  hl.exec_cmd("hyprctl setcursor capitaine-cursors-light 16")
end)

-- config section,keyboard,animations,mouse
hl.config({
  general = {
    gaps_in = 4,
    gaps_out = 8,
    border_size = 2,
    layout = "dwindle",
    col = {
      active_border = { colors = { "rgba(89b4faff)", "rgba(cba6f7ff)" }, angle = 45 },
      inactive_border = "rgba(313244ff)",
    },
  },
  decoration = {
    rounding = 8,
    blur = { enabled = false },
    shadow = { enabled = false },
  },
  input = {
    kb_layout = "fr", -- change if you use another layout, e.g. "us,ara"
    follow_mouse = 1,
  },
  misc = {
    disable_hyprland_logo = true,
    background_color = "rgb(1e1e2e)",
  },
})

hl.env("XCURSOR_THEME", "capitaine-cursors-light")
hl.env("XCURSOR_SIZE", "16")

-- curves
hl.curve("smooth", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.0 } } })
hl.curve("bounce", { type = "bezier", points = { { 0.2, 0.9 }, { 0.3, 1.15 } } })
hl.curve("quick",  { type = "bezier", points = { { 0.3, 0.0 }, { 0.8, 0.15 } } })

--animations
-- speed: lower number = faster
hl.animation({ leaf = "windowsIn",   enabled = true, speed = 4, bezier = "bounce", style = "popin 80%" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 2, bezier = "quick",  style = "popin 80%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3, bezier = "smooth" })
hl.animation({ leaf = "fade",        enabled = true, speed = 3, bezier = "smooth" })
hl.animation({ leaf = "workspaces",  enabled = true, speed = 4, bezier = "smooth", style = "slidefade 30%" })
hl.animation({ leaf = "layers",      enabled = true, speed = 3, bezier = "smooth", style = "popin 90%" })
hl.animation({ leaf = "border",      enabled = true, speed = 6, bezier = "smooth" })

-- apps
hl.bind(mod .. " + T", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + Return", hl.dsp.exec_cmd(menu))
hl.bind(mod .. " + E", hl.dsp.exec_cmd(files))
hl.bind(mod .. " + B", hl.dsp.exec_cmd(browser))

-- windows
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mod .. " + M", hl.dsp.exit())

-- clipboard history image and text
hl.bind(mod .. " + C", hl.dsp.exec_cmd("cliphist list | rofi -dmenu -i -display-columns 2 -p '\u{f0ea} ' | cliphist decode | wl-copy"))
hl.bind(mod .. " + SHIFT + C", hl.dsp.exec_cmd("cliphist wipe && notify-send -a Clipboard -i user-trash 'Clipboard cleared' 'Your copy history is empty'"))

-- change wallpaper and randomize
hl.bind(mod .. " + W", hl.dsp.exec_cmd("~/.config/hypr/wallmenu.sh"))
hl.bind(mod .. " + SHIFT + W", hl.dsp.exec_cmd("~/.config/hypr/random.sh"))

-- print a screenshot
hl.bind("Print", hl.dsp.exec_cmd("~/.config/hypr/shot.sh"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd("~/.config/hypr/shot.sh area"))

-- locks the screen
hl.bind(mod .. " + L", hl.dsp.exec_cmd("~/.config/hypr/lock.sh"))

-- power menu
hl.bind(mod .. " + Escape", hl.dsp.exec_cmd("~/.config/hypr/power.sh"))
 


for _, dir in ipairs({ "left", "right", "up", "down" }) do
  hl.bind(mod .. " + " .. dir, hl.dsp.focus({ direction = dir }))
end

-- workspaces 1 to 9 on the & to ç keys (AZERTY)
for i = 1, 9 do
  local key = "code:" .. (i + 9)
  hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
  hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- mouse: Super + drag to move or resize
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- volume keys

-- loading the colors based on the wallpaper corresponding colors
pcall(dofile, os.getenv("HOME") .. "/.config/hypr/colors.lua")

-- the window rule for network settings
hl.window_rule({ match = { class = "nmtui" }, float = true })

-- volume keys with popup
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("~/.config/hypr/volume.sh up"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("~/.config/hypr/volume.sh down"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("~/.config/hypr/volume.sh mute"), { locked = true })

-- dark theme for Qt apps
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

-- stop apps from maximizing themselves, so new windows split the screen
hl.window_rule({ name = "no-maximize", match = { class = ".*" }, suppress_event = "maximize" })

-- game mode toggle
hl.bind(mod .. " + G", hl.dsp.exec_cmd("~/.config/hypr/gamemode.sh"))

-- keep game mode after any reload (keep this at the bottom)
local flag = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/gamemode-on"
hl.on("hyprland.start", function() os.remove(flag) end)
local f = io.open(flag)
if f then
  f:close()
  hl.config({
    animations = { enabled = false },
    general = { gaps_in = 0, gaps_out = 0, border_size = 1 },
    decoration = { rounding = 0, blur = { enabled = false }, shadow = { enabled = false } },
  })
end

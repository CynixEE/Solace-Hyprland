#!/usr/bin/env bash
# ============================================================================
#  install.sh — Solace Hyprland: all-in-one installer + intro
#
#  Installs the Solace rice (https://github.com/CynixEE/Solace-Hyprland) on a
#  fresh Arch Linux base install, Omarchy-style:
#
#    1. preflight checks (Arch x86_64, normal user, network, sudo, disk)
#    2. system update + gum + terminus-font FIRST (real install; dry-run only
#       prints the command), so the console and TUI can render the intro
#    3. Linux console font -> ter-128b immediately (session-only)
#    4. the embedded SOLACE intro plays (same animation as intro.sh, no
#       separate file)
#    5. the message screen: Rebel-font "Solace" logo + the plan box, then
#       "press Enter" — base tools are installed, configs are still untouched
#    6. the install itself: a pinned dashboard header with a live progress bar
#       (step count + %) above the numbered sections; optional SDDM Sugar Candy
#       theme + wallpaper resolution, optional Brave browser (real install only,
#       from the AUR), packages, backup + deploy, services, summary, reboot
#
#  Run it from the root of the Solace-Hyprland repo (next to .config/, and
#  wallpapers/) as your normal user, from a TTY on a fresh Arch base install:
#
#      ./install.sh [options]
#
#  Options:
#      --fast            halve the intro animation delays
#      --no-intro        skip the intro animation (the plan + Enter gate remain)
#      --yes, -y         skip the Enter gate, the SDDM/browser questions and the
#                        reboot question (combine with --no-intro for unattended runs)
#      --dry-run, -n     print what would be done; changes nothing except the
#                        session-only ter-128b console font preview
#      --skip-sddm       do not offer the Sugar Candy SDDM theme
#      --skip-packages   do not run pacman (configs/services only)
#      --no-color        plain output, no colors, static intro
#      -h, --help        show help
#
#  Environment:
#      NO_COLOR=1        same as --no-color
#
#  Exit codes: 0 success, 1 failure, 2 bad usage, 130 cancelled.
#
#  The intro below is intro.sh embedded verbatim inside run_intro(); it runs in
#  a subshell and keeps its own --fast/--static/--no-alt-screen options.
# ============================================================================

set -Eeuo pipefail
# UTF-8 so ${line:i:1} and ${#line} slice/count characters, not bytes.
export LC_ALL=C.UTF-8

# ---------------------------------------------------------------------------
# options
# ---------------------------------------------------------------------------
FAST=0
RUN_INTRO=1
ASSUME_YES=0
DRY_RUN=0
SKIP_SDDM=0
SKIP_PACKAGES=0
NO_COLOR_OPT=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Installs the Solace Hyprland rice on Arch Linux. Run it from the root of the
Solace-Hyprland repo as your normal user, in a TTY on a fresh Arch base.

  --fast            halve the intro animation delays
  --no-intro        skip the intro animation (the plan + Enter gate remain)
  --yes, -y         skip the Enter gate and the SDDM / browser / reboot questions
  --dry-run, -n     print what would be done; change nothing (the session-only
                    ter-128b console font preview is still applied on a TTY)
  --skip-sddm       do not offer the Sugar Candy SDDM theme
  --skip-packages   do not run pacman (configs/services only)
  --no-color        plain output, no colors, static intro
  -h, --help        show this help

Environment:
  NO_COLOR=1        same as --no-color

Exit codes: 0 success, 1 failure, 2 bad usage, 130 cancelled.
EOF
}

while (( $# )); do
  case "$1" in
    --fast)          FAST=1 ;;
    --no-intro)      RUN_INTRO=0 ;;
    --yes|-y)        ASSUME_YES=1 ;;
    --dry-run|-n)    DRY_RUN=1 ;;
    --skip-sddm)     SKIP_SDDM=1 ;;
    --skip-packages) SKIP_PACKAGES=1 ;;
    --no-color)      NO_COLOR_OPT=1 ;;
    -h|--help)       usage; exit 0 ;;
    *)               printf 'install.sh: unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

# ---------------------------------------------------------------------------
# constants + state
# ---------------------------------------------------------------------------
REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

LOG_FILE=/dev/null
SUDO_KEEPALIVE_PID=0
HAVE_GUM=0
USE_GUM=0
TTY=0
IS_CONSOLE=0
INSTALL_SDDM=0
INSTALL_BRAVE=0
AUR_HELPER="yay"
SDDM_BG="Backgrounds/cynix-aurora-1920x1080.png"
SDDM_RES="1080p"
SDDM_W=1920
SDDM_H=1080
KEYBOARD_LAYOUT=""
KEYBOARD_SDDM=0
KEYBOARD_HYPR=0
FAILED_TITLE=""
DIED=0
INTRO_ACTIVE=0
BACKUP_ARCHIVE=""
FONT_NOTE=""
CANCELLED_MSG=0
PREFLIGHT_WARNINGS=()
PIN_HEADER=0
SCROLL_ACTIVE=0
PIN_PAUSED=0
PROGRESS_BAR_ROW=0
TASKS_TOTAL=13
TASKS_DONE=0
PROGRESS_LABEL="Starting"
PROGRESS_LINE=""
BAR_WIDTH=28
STAMP=$(date +%Y%m%d-%H%M%S)
STATE_DIR="$HOME/.local/state/solace"
BACKUP_DIR="$STATE_DIR/backups"

if [[ -t 0 && -t 1 ]]; then TTY=1; fi
if (( TTY )); then
  if [[ ${TERM:-} == linux ]]; then IS_CONSOLE=1; fi
  if (( ! IS_CONSOLE )); then
    # A real virtual console (/dev/ttyN, /dev/console) counts even when TERM
    # was overridden: it can only draw ter-128b-safe glyphs and setfont works.
    _solace_tty=$(tty 2>/dev/null || true)
    case $_solace_tty in
      /dev/tty[0-9]*|/dev/console) IS_CONSOLE=1 ;;
    esac
    unset _solace_tty
  fi
fi

# ---------------------------------------------------------------------------
# look & feel
# ---------------------------------------------------------------------------
COLOR_MODE=none
C_LIGHT=""; C_MID=""; C_DARK=""; C_OK=""; C_ERR=""; C_ACC=""; C_CHIP=""
C_LOGO_TOP=""; C_LOGO_BOT=""; C_SHADOW=""
C_BOLD=""; C_DIM=""; R=""
declare -a C_LOGO_ROW=()
GUM_ACCENT=""
OK_MARK="[ok]"; FAIL_MARK="[!!]"; ARROW="->"; BULLET="*"; DRY_MARK="[ ]"
RULE_CHAR="-"; RULE_WIDTH=72; TERM_COLS=80; TERM_ROWS=24
BOX_STYLE="ascii"
BOX_TL="+"; BOX_TR="+"; BOX_BL="+"; BOX_BR="+"; BOX_H="-"; BOX_V="|"; BOX_DOT="-"
BOX_INNER=58
PLAN_W=70

# Rebel ASCII text art wordmark ("Solace"), from the figlet "Rebel" font
# by Valerie Mates (based on Ron Bliss' MS-DOS Rebel), rendered at 55x8.
# It uses only full blocks (U+2588) and medium shade (U+2592) plus spaces,
# all of which exist in ter-128b, VGA 8x16 and normal terminal fonts.
mapfile -t REBEL_LOGO <<'LOGO'
  █████████           ████
 ███▒▒▒▒▒███         ▒▒███
▒███    ▒▒▒   ██████  ▒███   ██████    ██████   ██████
▒▒█████████  ███▒▒███ ▒███  ▒▒▒▒▒███  ███▒▒███ ███▒▒███
 ▒▒▒▒▒▒▒▒███▒███ ▒███ ▒███   ███████ ▒███ ▒▒▒ ▒███████
 ███    ▒███▒███ ▒███ ▒███  ███▒▒███ ▒███  ███▒███▒▒▒
▒▒█████████ ▒▒██████  █████▒▒████████▒▒██████ ▒▒██████
 ▒▒▒▒▒▒▒▒▒   ▒▒▒▒▒▒  ▒▒▒▒▒  ▒▒▒▒▒▒▒▒  ▒▒▒▒▒▒   ▒▒▒▒▒▒
LOGO
REBEL_H=${#REBEL_LOGO[@]}
REBEL_W=55
TAG_TEXT='* Lightweight · Blazing Fast · High-End Feel *'

detect_color() {
  COLOR_MODE=none
  (( NO_COLOR_OPT )) && return 0
  [[ -n ${NO_COLOR:-} ]] && return 0
  [[ -t 1 ]] || return 0
  [[ -z ${TERM:-} || ${TERM:-} == dumb ]] && return 0
  case "${COLORTERM:-}:${TERM:-}" in
    *truecolor*|*24bit*|*kitty*|*direct*) COLOR_MODE=true ;;
    *256color*|*256col*)                    COLOR_MODE=256 ;;
    *)                                      COLOR_MODE=16 ;;
  esac
}

init_colors() {
  local e=$'\e'
  case "$COLOR_MODE" in
    true)
      C_LIGHT="${e}[38;2;175;215;255m"
      C_MID="${e}[38;2;135;175;215m"
      C_DARK="${e}[38;2;95;135;175m"
      C_OK="${e}[38;2;166;227;161m"
      C_ERR="${e}[38;2;243;139;168m"
      C_ACC="${e}[38;2;250;179;135m"
      C_CHIP="${e}[48;2;95;135;175m${e}[38;2;17;17;27m${e}[1m"
      C_LOGO_TOP="${e}[38;2;234;244;255m"
      C_LOGO_BOT="${e}[38;2;124;166;224m"
      C_SHADOW="${e}[38;2;66;82;110m"
      GUM_ACCENT="#afd7ff"
      ORANGE_CHIP="#fab387"
      ;;
    256)
      C_LIGHT="${e}[38;5;153m"
      C_MID="${e}[38;5;110m"
      C_DARK="${e}[38;5;67m"
      C_OK="${e}[38;5;151m"
      C_ERR="${e}[38;5;211m"
      C_ACC="${e}[38;5;216m"
      C_CHIP="${e}[48;5;67m${e}[38;5;233m${e}[1m"
      C_LOGO_TOP="${e}[38;5;195m"
      C_LOGO_BOT="${e}[38;5;111m"
      C_SHADOW="${e}[38;5;60m"
      GUM_ACCENT="153"
      ORANGE_CHIP="216"
      ;;
    16)
      C_LIGHT="${e}[94m"
      C_MID="${e}[94m"
      C_DARK="${e}[34m"
      C_OK="${e}[92m"
      C_ERR="${e}[31m"
      C_ACC="${e}[94m"
      C_CHIP="${e}[7m${e}[1m"
      C_LOGO_TOP="${e}[96m"
      C_LOGO_BOT="${e}[94m"
      C_SHADOW="${e}[90m"
      GUM_ACCENT="12"
      ORANGE_CHIP="12"
      ;;
    *)
      C_LIGHT=""; C_MID=""; C_DARK=""; C_OK=""; C_ERR=""; C_ACC=""; C_CHIP=""
      C_LOGO_TOP=""; C_LOGO_BOT=""; C_SHADOW=""
      GUM_ACCENT=""; ORANGE_CHIP=""
      ;;
  esac
  if [[ $COLOR_MODE != none ]]; then
    C_BOLD="${e}[1m"
    C_DIM="${e}[90m"
    R="${e}[0m"
  fi

  # Box drawing depends on what the terminal can render, not on whether color
  # is on: kitty/UTF-8 terminals get smooth rounded lines even with --no-color.
  # The Linux console (ter-128b) has no rounded corners but does have the
  # connected square box glyphs, so use those instead of ASCII + and |.
  local utf8=0
  case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in
    *UTF-8*|*utf-8*|*UTF8*|*utf8*) utf8=1 ;;
  esac
  if [[ ${TERM:-} == dumb ]] || (( ! utf8 )); then
    BOX_STYLE="ascii"
  elif (( IS_CONSOLE )); then
    BOX_STYLE="console"
  else
    BOX_STYLE="unicode"
  fi

  case "$BOX_STYLE" in
    unicode)
      OK_MARK="✔"; FAIL_MARK="✘"; ARROW="→"; BULLET="▸"; DRY_MARK="○"
      RULE_CHAR="─"
      BOX_TL="╭"; BOX_TR="╮"; BOX_BL="╰"; BOX_BR="╯"; BOX_H="─"; BOX_V="│"; BOX_DOT="·"
      ;;
    console)
      OK_MARK="+"; FAIL_MARK="x"; ARROW="→"; BULLET="*"; DRY_MARK="o"
      RULE_CHAR="─"
      BOX_TL="┌"; BOX_TR="┐"; BOX_BL="└"; BOX_BR="┘"; BOX_H="─"; BOX_V="│"; BOX_DOT="·"
      ;;
    *)
      OK_MARK="[ok]"; FAIL_MARK="[!!]"; ARROW="->"; BULLET="*"; DRY_MARK="[ ]"
      RULE_CHAR="-"
      BOX_TL="+"; BOX_TR="+"; BOX_BL="+"; BOX_BR="+"; BOX_H="-"; BOX_V="|"; BOX_DOT="-"
      ;;
  esac

  # Build a vertical gradient for the main logo strokes (top light -> bottom
  # blue) and keep the shaded strokes (▒) a genuinely dark, desaturated shadow.
  C_LOGO_ROW=()
  local r t
  for (( r = 0; r < REBEL_H; r++ )); do
    if (( REBEL_H > 1 )); then
      t=$(( r * 100 / (REBEL_H - 1) ))
    else
      t=0
    fi
    case "$COLOR_MODE" in
      true)
        local r0=234 g0=244 b0=255 r1=124 g1=166 b1=224 rr gg bb
        rr=$(( r0 + (r1 - r0) * t / 100 ))
        gg=$(( g0 + (g1 - g0) * t / 100 ))
        bb=$(( b0 + (b1 - b0) * t / 100 ))
        C_LOGO_ROW[$r]="${e}[38;2;${rr};${gg};${bb}m"
        ;;
      256)
        if (( t < 34 )); then C_LOGO_ROW[$r]="${e}[38;5;195m"
        elif (( t < 67 )); then C_LOGO_ROW[$r]="${e}[38;5;153m"
        else C_LOGO_ROW[$r]="${e}[38;5;111m"; fi
        ;;
      16)
        if (( t < 50 )); then C_LOGO_ROW[$r]="${e}[96m"
        else C_LOGO_ROW[$r]="${e}[94m"; fi
        ;;
      *)
        C_LOGO_ROW[$r]=""
        ;;
    esac
  done
}

setup_ui() {
  local cols=80 rows=24 sz=""
  if (( TTY )); then
    sz=$(stty size 2>/dev/null || true)
    if [[ $sz =~ ^([0-9]+)[[:space:]]+([0-9]+)$ ]]; then
      rows=${BASH_REMATCH[1]}
      cols=${BASH_REMATCH[2]}
    elif [[ ${COLUMNS:-} =~ ^[0-9]+$ ]]; then
      cols=$COLUMNS
    fi
  fi
  [[ $cols =~ ^[0-9]+$ ]] || cols=80
  [[ $rows =~ ^[0-9]+$ ]] || rows=24
  TERM_COLS=$cols
  TERM_ROWS=$rows
  RULE_WIDTH=$(( cols - 4 ))
  if (( RULE_WIDTH > 72 )); then RULE_WIDTH=72; fi
  if (( RULE_WIDTH < 36 )); then RULE_WIDTH=36; fi
}

clear_screen() {
  if (( TTY )) && [[ $COLOR_MODE != none ]]; then
    printf '\e[2J\e[H'
  fi
}

repeat_char() { # $1 = character, $2 = count
  local out="" i=0
  while (( i < $2 )); do
    out+=$1
    i=$(( i + 1 ))
  done
  printf '%s' "$out"
}

# ---------------------------------------------------------------------------
# output helpers
# ---------------------------------------------------------------------------
log() {
  if [[ $LOG_FILE != /dev/null ]]; then
    printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >>"$LOG_FILE" 2>/dev/null || true
  fi
  return 0
}

say() { printf '%s\n' "$*"; }

ok() { printf '  %s%s%s %s\n' "$C_OK" "$OK_MARK" "$R" "$*"; }

warn() { printf '  %s%s%s %s\n' "$C_ACC" "$FAIL_MARK" "$R" "$*" >&2; }

die() {
  DIED=1
  printf '\n  %s%s %s%s\n' "$C_ERR" "$FAIL_MARK" "$*" "$R" >&2
  if [[ $LOG_FILE != /dev/null && -f $LOG_FILE ]]; then
    printf '  Log: %s\n' "$LOG_FILE" >&2
  fi
  exit 1
}

chip() { # $1 = number
  if [[ $COLOR_MODE == none ]]; then
    printf '[%s]' "$1"
  else
    printf '%s %s %s' "$C_CHIP" "$1" "$R"
  fi
}

# section "01" "System"   ->   [01]  System  ──────────────
section() {
  local num="$1" title="$2" used=0 rest=0
  if [[ -n $num ]]; then
    used=$(( ${#num} + 2 + 2 + ${#title} + 2 ))
    rest=$(( RULE_WIDTH - used ))
    if (( rest < 4 )); then rest=4; fi
    printf '\n  %s  %s%s%s  %s%s%s\n' \
      "$(chip "$num")" "$C_BOLD$C_LIGHT" "$title" "$R" "$C_DARK" "$(repeat_char "$RULE_CHAR" "$rest")" "$R"
  else
    used=$(( ${#title} + 2 ))
    rest=$(( RULE_WIDTH - used ))
    if (( rest < 4 )); then rest=4; fi
    printf '\n  %s%s%s  %s%s%s\n' \
      "$C_BOLD$C_LIGHT" "$title" "$R" "$C_DARK" "$(repeat_char "$RULE_CHAR" "$rest")" "$R"
  fi
}

draw_logo() {
  local line i n out tagpad pad_left pad_right r ch maincc

  if (( TERM_COLS >= REBEL_W + 2 )); then
    pad_left=$(( (TERM_COLS - REBEL_W) / 2 ))
    if (( pad_left < 2 )); then pad_left=2; fi
    for (( r = 0; r < REBEL_H; r++ )); do
      line=${REBEL_LOGO[$r]}
      n=${#line}
      pad_right=$(( REBEL_W - n ))
      if [[ $COLOR_MODE == none ]]; then
        printf '%*s%s%*s\n' "$pad_left" '' "$line" "$pad_right" ''
      else
        maincc=${C_LOGO_ROW[$r]}
        out=""
        for (( i = 0; i < n; i++ )); do
          ch=${line:i:1}
          case "$ch" in
            '█') out+="${maincc}${ch}" ;;
            '▒') out+="${C_SHADOW}${ch}" ;;
            *)   out+="${ch}" ;;
          esac
        done
        printf '%*s%s%s%*s\n' "$pad_left" '' "$out" "$R" "$pad_right" ''
      fi
    done
  else
    # Too narrow for the 55-column art: keep the brand as a single accent line.
    tagpad=$(( (TERM_COLS - 13) / 2 ))
    if (( tagpad < 2 )); then tagpad=2; fi
    if [[ $COLOR_MODE == none ]]; then
      printf '%*sS O L A C E\n' "$tagpad" ''
    else
      printf '%*s%s%sS O L A C E%s\n' "$tagpad" '' "$C_BOLD" "$C_LIGHT" "$R"
    fi
  fi

  tagpad=$(( (TERM_COLS - ${#TAG_TEXT}) / 2 ))
  if (( tagpad < 2 )); then tagpad=2; fi
  if [[ $COLOR_MODE == none ]]; then
    printf '%*s%s\n\n' "$tagpad" '' "$TAG_TEXT"
  else
    printf '%*s%s%s%s\n\n' "$tagpad" '' "$C_DIM" "$TAG_TEXT" "$R"
  fi
}

# ---------------------------------------------------------------------------
# progress bar (overall install progress)
# ---------------------------------------------------------------------------
progress_init() {
  local w=$(( TERM_COLS - 50 ))
  if (( w < 12 )); then w=12; fi
  if (( w > 36 )); then w=36; fi
  BAR_WIDTH=$w
}

progress_render() { # sets PROGRESS_LINE
  local pct=0 filled i bar="" label=$PROGRESS_LABEL avail maxlab pctstr
  if (( TASKS_TOTAL > 0 )); then
    pct=$(( (TASKS_DONE * 100 + TASKS_TOTAL / 2) / TASKS_TOTAL ))
  fi
  if (( pct > 100 )); then pct=100; fi
  filled=$(( (TASKS_DONE * BAR_WIDTH + TASKS_TOTAL / 2) / TASKS_TOTAL ))
  if (( filled > BAR_WIDTH )); then filled=BAR_WIDTH; fi

  if [[ $COLOR_MODE == none ]]; then
    for (( i = 0; i < filled; i++ )); do bar+="#"; done
    for (( i = filled; i < BAR_WIDTH; i++ )); do bar+="-"; done
    maxlab=$(( TERM_COLS - (2 + BAR_WIDTH + 2 + 2 + 4 + 2 + 1 + 2) ))
    if (( maxlab < 8 )); then maxlab=8; fi
    if (( ${#label} > maxlab )); then label=${label:0:maxlab}; fi
    printf -v pctstr '%3d%%' "$pct"
    PROGRESS_LINE="  [${bar}]  ${pctstr}  ${BOX_DOT}  ${label}"
    return 0
  fi

  for (( i = 0; i < filled; i++ )); do bar+="${C_LIGHT}█"; done
  for (( i = filled; i < BAR_WIDTH; i++ )); do bar+="${C_DARK}░"; done
  bar+="${R}"
  avail=$(( TERM_COLS - (2 + BAR_WIDTH + 2 + 4 + 2 + 1 + 2) ))
  if (( avail < 8 )); then avail=8; fi
  if (( ${#label} > avail )); then label=${label:0:avail}; fi
  printf -v pctstr '%3d%%' "$pct"
  PROGRESS_LINE="  ${bar}  ${C_BOLD}${C_LIGHT}${pctstr}${R}  ${C_DIM}${BOX_DOT}${R}  ${label}"
}

progress_redraw() {
  progress_render
  if (( PIN_HEADER && PROGRESS_BAR_ROW > 0 )); then
    # repaint the pinned bar row without moving the cursor in the output area
    printf '\e7\e[%d;1H\e[2K%s\e8' "$PROGRESS_BAR_ROW" "$PROGRESS_LINE"
  else
    printf '%s\n' "$PROGRESS_LINE"
  fi
}

progress_advance() { # $1 = label of the finished task, optional $2 = task count
  local count=${2:-1} label=$1
  TASKS_DONE=$(( TASKS_DONE + count ))
  if (( TASKS_DONE >= TASKS_TOTAL )); then
    TASKS_DONE=$TASKS_TOTAL
    label="Done"
  fi
  PROGRESS_LABEL=$label
  progress_redraw
}

# Draw the bar on the row right below the logo/tagline, then pin the header
# above a scroll region so sections scroll underneath while the bar stays.
setup_pinned_progress() {
  PROGRESS_BAR_ROW=$(( REBEL_H + 3 ))
  progress_redraw
  printf '\e[%d;%dr' "$(( PROGRESS_BAR_ROW + 1 ))" "$TERM_ROWS"
  printf '\e[%d;1H' "$(( PROGRESS_BAR_ROW + 1 ))"
  SCROLL_ACTIVE=1
}

reset_scroll() {
  if (( SCROLL_ACTIVE )); then
    printf '\e[r'
    SCROLL_ACTIVE=0
  fi
}

# Interactive prompts (read, gum confirm) misbehave inside a partial scroll
# region: drop the pin before asking, then repaint a clean dashboard after.
pause_pinned() {
  if (( SCROLL_ACTIVE )); then
    reset_scroll
    PIN_PAUSED=1
    # Resetting the scroll region homes the cursor on VT terminals; move the
    # prompt down to the bottom line so it never draws over the pinned header.
    if (( TTY )); then
      printf '\e[%d;1H\e[2K' "$TERM_ROWS"
    fi
  fi
}

restore_pinned() {
  if (( PIN_PAUSED )); then
    PIN_PAUSED=0
    if (( TTY )) && [[ $COLOR_MODE != none ]]; then
      clear_screen
      draw_logo
      setup_pinned_progress
    fi
  fi
}

# ---------------------------------------------------------------------------
# plan box + Enter gate (after the intro; base tools are installed, configs untouched)
# ---------------------------------------------------------------------------
PLAN_LINES=(
  "Install Hyprland + the Solace stack and XDG user folders"
  "Set this console's font to ter-128b (this session only)"
  "Back up ~/.config, then install the Solace configs"
  "Copy wallpapers, fix the dark GTK theme and helper scripts"
  "Optionally install the SDDM Sugar Candy login theme"
  "Enable NetworkManager and power-profiles-daemon"
)

plan_top() {
  local title="What this will do"
  local fill=$(( PLAN_W - ${#title} - 3 ))
  if (( fill < 2 )); then fill=2; fi
  printf '  %s%s%s%s%s %s%s%s %s%s%s%s\n' \
    "$C_DARK" "$BOX_TL" "$BOX_H" "$R" \
    "" "$C_BOLD$C_LIGHT" "$title" "$R" \
    "$C_DARK" "$(repeat_char "$BOX_H" "$fill")" "$BOX_TR" "$R"
}

plan_row() {
  local text=$1 bullet="  $BULLET"
  local pad=$(( PLAN_W - 3 - ${#bullet} - ${#text} ))
  if (( pad < 0 )); then pad=0; fi
  printf '  %s%s%s %s%s%s %s' "$C_DARK" "$BOX_V" "$R" "$C_ACC" "$bullet" "$R" "$text"
  printf '%*s' "$pad" ''
  printf ' %s%s%s\n' "$C_DARK" "$BOX_V" "$R"
}

plan_bottom() {
  printf '  %s%s%s%s%s%s\n' "$C_DARK" "$BOX_BL" "$(repeat_char "$BOX_H" "$PLAN_W")" "$BOX_BR" "$R"
}

show_plan() {
  local line
  if (( TERM_COLS >= PLAN_W + 6 )) && [[ $COLOR_MODE != none ]]; then
    plan_top
    for line in "${PLAN_LINES[@]}"; do plan_row "$line"; done
    plan_bottom
  else
    say ""
    for line in "${PLAN_LINES[@]}"; do
      say "  $BULLET $line"
    done
  fi
  say ""
  if (( DRY_RUN )); then
    printf '  %s%s%s %sDry run:%s no packages, configs or services will be changed.\n\n' \
      "$C_ACC" "$DRY_MARK" "$R" "$C_BOLD" "$R"
  fi
}

# "Press Enter to start the install" with a soft bright/dim pulse. Other keys
# are ignored so only Enter (or Ctrl+C, via the INT trap) leaves this gate.
wait_for_enter() {
  if (( ! TTY || ASSUME_YES )); then
    return 0
  fi
  local text="Press Enter to start the install"
  local hint="Ctrl+C to cancel"
  local bright="${C_BOLD}${text}${R}  ${C_DIM}${BOX_DOT}  ${C_ACC}${hint}${R}"
  local dimmed="${C_DIM}${text}  ${BOX_DOT}  ${hint}${R}"
  local dim=0 rc=0 key=""

  if [[ $COLOR_MODE == none ]]; then
    printf '  %s Press Enter to start the install (Ctrl+C to cancel): ' "$BULLET"
    IFS= read -r _ || true
    printf '\n'
    return 0
  fi

  printf '  %s%s%s %s' "$C_LIGHT" "$BULLET" "$R" "$bright"
  while :; do
    if IFS= read -rsn1 -t 0.6 key 2>/dev/null; then
      if [[ -z $key || $key == $'\r' || $key == $'\n' ]]; then
        break
      fi
    else
      rc=$?
      if (( rc <= 128 )); then
        break
      fi
      if (( dim )); then dim=0; else dim=1; fi
      if (( dim )); then
        printf '\r\e[2K  %s%s%s %s' "$C_DIM" "$BULLET" "$R" "$dimmed"
      else
        printf '\r\e[2K  %s%s%s %s' "$C_LIGHT" "$BULLET" "$R" "$bright"
      fi
    fi
  done
  printf '\n\n'
}

# ---------------------------------------------------------------------------
# logged command execution
# ---------------------------------------------------------------------------
run_logged() {
  local logfile=$1
  shift
  { printf '\n+ %s\n' "$(printf '%q ' "$@")"; "$@"; } >>"$logfile" 2>&1
}
export -f run_logged

run_step() {
  local title=$1
  shift
  if (( DRY_RUN )); then
    local pad
    pad=$(repeat_char ' ' 6)
    printf '  %s%s%s %s\n' "$C_ACC" "$DRY_MARK" "$R" "$title"
    printf '  %s%s%s %s%s%s\n' "$C_DIM" "$pad" "$ARROW" "$(printf '%q ' "$@")" "$R"
    return 0
  fi
  log "step: $title :: $*"
  if (( USE_GUM )); then
    local -a gflags=(--spinner dot --title "$title")
    if [[ -n $GUM_ACCENT ]]; then
      gflags+=(--spinner.foreground "$GUM_ACCENT" --title.foreground "$GUM_ACCENT")
    fi
    if gum spin "${gflags[@]}" -- bash -c 'run_logged "$@"' _ "$LOG_FILE" "$@"; then
      ok "$title"
      return 0
    fi
  elif (( TTY )) && [[ $COLOR_MODE != none ]]; then
    # swap the in-progress line in place for the result line
    printf '\r\e[2K  %s%s%s %s' "$C_DIM" "$ARROW" "$R" "$title"
    if run_logged "$LOG_FILE" "$@"; then
      printf '\r\e[2K'
      ok "$title"
      return 0
    fi
    printf '\r\e[2K'
  else
    printf '  %s%s%s %s\n' "$C_DIM" "$ARROW" "$R" "$title"
    if run_logged "$LOG_FILE" "$@"; then
      ok "$title"
      return 0
    fi
  fi
  FAILED_TITLE=$title
  printf '  %s%s%s %s\n' "$C_ACC" "$FAIL_MARK" "$R" "$title" >&2
  return 1
}

ask_after_failure() {
  local title=$1
  printf '\n  %sLast lines of %s:%s\n' "$C_DIM" "$LOG_FILE" "$R" >&2
  tail -n 15 "$LOG_FILE" 2>/dev/null | sed 's/^/    /' >&2 || true
  say ""
  if [[ ! -t 0 ]]; then
    return 1
  fi
  local choice=""
  if (( USE_GUM )); then
    local -a gflags=(--header "Step failed: $title")
    if [[ -n $GUM_ACCENT ]]; then
      gflags+=(--cursor.foreground "$GUM_ACCENT" --header.foreground "$GUM_ACCENT")
    fi
    choice=$(gum choose "${gflags[@]}" "Retry" "Skip this step" "Abort install") || choice="Abort install"
  else
    local ans=""
    printf '  %s%s%s retry / %s%s%s skip / %s%s%s abort? ' \
      "$C_OK" "[r]" "$R" "$C_LIGHT" "[s]" "$R" "$C_ERR" "[a]" "$R"
    read -r ans || true
    case "$ans" in
      r*|R*) choice="Retry" ;;
      s*|S*) choice="Skip this step" ;;
      *)     choice="Abort install" ;;
    esac
  fi
  case "$choice" in
    Retry)            return 0 ;;
    "Skip this step") return 2 ;;
    *)                return 1 ;;
  esac
}

# Like run_step, but offers Retry / Skip / Abort on failure.
run_step_soft() {
  local rc=0
  while :; do
    if run_step "$@"; then
      return 0
    fi
    rc=0
    ask_after_failure "$1" || rc=$?
    case "$rc" in
      0) continue ;;
      2) warn "Skipped: $1 (see $LOG_FILE)"; return 0 ;;
      *) die "Aborted after failure in: $1" ;;
    esac
  done
}

# ---------------------------------------------------------------------------
# preflight
# ---------------------------------------------------------------------------
preflight() {
  if (( EUID == 0 )); then
    die "Run install.sh as your normal user, not root (sudo is used when needed)."
  fi

  local hard=1
  if (( DRY_RUN )); then hard=0; fi

  if [[ ! -r /etc/arch-release ]]; then
    if (( hard )); then
      die "This installer targets Arch Linux (no /etc/arch-release found)."
    else
      PREFLIGHT_WARNINGS+=("Not Arch Linux; continuing because --dry-run was given.")
    fi
  fi

  if [[ $(uname -m) != x86_64 ]]; then
    if (( hard )); then
      die "Unsupported architecture $(uname -m); Solace targets x86_64 Arch Linux."
    else
      PREFLIGHT_WARNINGS+=("Architecture $(uname -m) is not x86_64.")
    fi
  fi

  if ! command -v pacman >/dev/null 2>&1; then
    if (( hard )); then die "pacman not found."; else PREFLIGHT_WARNINGS+=("pacman not found."); fi
  fi
  if ! command -v sudo >/dev/null 2>&1; then
    if (( hard )); then die "sudo not found."; else PREFLIGHT_WARNINGS+=("sudo not found."); fi
  fi

  local online=1
  if command -v curl >/dev/null 2>&1; then
    curl -fsSI --max-time 10 https://archlinux.org/ >/dev/null 2>&1 || online=0
  elif command -v ping >/dev/null 2>&1; then
    ping -c 1 -W 5 archlinux.org >/dev/null 2>&1 || online=0
  fi
  if (( ! online )); then
    if (( hard )); then
      die "No network connection (could not reach archlinux.org)."
    else
      PREFLIGHT_WARNINGS+=("Network check failed; continuing anyway (--dry-run).")
    fi
  fi

  local avail=""
  avail=$(df -Pk / 2>/dev/null | awk 'NR==2 {print $4}') || avail=""
  if [[ $avail =~ ^[0-9]+$ ]] && (( avail < 2097152 )); then
    if (( hard )); then
      die "Not enough free disk space on / (need about 2 GB, have $(( avail / 1024 )) MB)."
    else
      PREFLIGHT_WARNINGS+=("Low disk space on / (have $(( avail / 1024 )) MB).")
    fi
  fi

  if [[ ! -d $REPO_DIR/.config ]]; then
    die "Solace payload missing: $REPO_DIR/.config not found. Run install.sh from the root of the Solace-Hyprland repo."
  fi
  if [[ ! -d $REPO_DIR/wallpapers ]]; then
    die "Solace payload missing: $REPO_DIR/wallpapers not found. Run install.sh from the root of the Solace-Hyprland repo."
  fi

  if (( ! DRY_RUN )); then
    sudo -v || die "sudo authentication failed."
    (
      while true; do
        sudo -n true 2>/dev/null || true
        sleep 50
        kill -0 "$$" 2>/dev/null || exit 0
      done
    ) >/dev/null 2>&1 &
    SUDO_KEEPALIVE_PID=$!

    LOG_FILE=/var/log/solace-install.log
    if ! { sudo touch "$LOG_FILE" && sudo chown "$(id -un):$(id -gn)" "$LOG_FILE"; } 2>/dev/null; then
      LOG_FILE="$STATE_DIR/install.log"
      mkdir -p "$STATE_DIR"
      : >>"$LOG_FILE"
      warn "Could not write /var/log/solace-install.log; logging to $LOG_FILE instead."
    fi
    printf '\n===== Solace install %s =====\n' "$(date '+%Y-%m-%d %H:%M:%S')" >>"$LOG_FILE" || true
    log "repo: $REPO_DIR  user: $(id -un)  args: fast=$FAST intro=$RUN_INTRO yes=$ASSUME_YES sddm=$SKIP_SDDM pkgs=$SKIP_PACKAGES"
  fi
}

# ---------------------------------------------------------------------------
# console font (switches right away, before the plan text and the intro)
# ---------------------------------------------------------------------------
apply_console_font() {
  local font_file=/usr/share/kbd/consolefonts/ter-128b.psf.gz
  if (( ! IS_CONSOLE )); then
    FONT_NOTE="ter-128b is a Linux console (TTY) font; this terminal (${TERM:-unknown}) keeps its own font."
    log "not a Linux console (TERM=${TERM:-}); skipping setfont ter-128b"
    return 0
  fi

  if [[ ! -e $font_file ]]; then
    if (( DRY_RUN )); then
      say "  ${C_ACC}${DRY_MARK}${R} terminus-font is not installed yet; a real run installs it, then runs: setfont ter-128b"
      say ""
      return 0
    fi
    if (( SKIP_PACKAGES )); then
      warn "terminus-font is not installed (--skip-packages); keeping the current console font"
      say ""
      return 0
    fi
    if ! run_step "Installing terminus-font for the console" \
      sudo pacman -S --needed --noconfirm terminus-font; then
      warn "Could not install terminus-font; keeping the current console font"
      say ""
      return 0
    fi
  fi

  # Session-only and harmless, so --dry-run applies it too. setfont needs root
  # on newer kernels: passwordless sudo first in dry-run, then a normal sudo
  # prompt that is only used for this font preview; a real run has sudo cached.
  local switched=0
  if setfont ter-128b 2>/dev/null; then
    switched=1
  elif (( DRY_RUN )); then
    if sudo -n setfont ter-128b 2>/dev/null; then
      switched=1
    elif [[ -t 0 ]]; then
      say "  ${C_DIM}ter-128b preview needs root on this kernel; sudo is only used to switch the console font.${R}"
      if sudo setfont ter-128b 2>/dev/null; then switched=1; fi
    fi
  elif sudo setfont ter-128b 2>/dev/null; then
    switched=1
  fi

  if (( switched )); then
    if (( DRY_RUN )); then
      ok "Console font switched to ter-128b for this preview (this session only)"
    else
      ok "Console font set to ter-128b (this session only)"
    fi
  elif (( DRY_RUN )); then
    warn "Could not preview ter-128b in dry-run (sudo/setfont failed); a real run applies it"
  else
    warn "Could not set ter-128b on this console (setfont failed); keeping the current font"
  fi
  say ""
}

# ---------------------------------------------------------------------------
# intro (intro.sh is embedded below as run_intro)
# ---------------------------------------------------------------------------
run_intro_step() {
  local -a iargs=()
  if (( FAST )); then iargs+=(--fast); fi
  if (( NO_COLOR_OPT )); then iargs+=(--no-color); fi
  local rc=0
  INTRO_ACTIVE=1
  ( trap - ERR EXIT; set +Ee; run_intro "${iargs[@]}" ) || rc=$?
  INTRO_ACTIVE=0
  case "$rc" in
    0) ;;
    130)
      DIED=1
      if (( ! CANCELLED_MSG )); then
        CANCELLED_MSG=1
        say ""
        say "  Install cancelled."
      fi
      exit 130
      ;;
    *)
      die "The intro exited unexpectedly (code $rc)."
      ;;
  esac
  log "intro finished"
}

# ---------------------------------------------------------------------------
# system update + gum + terminus-font (runs FIRST, before font/intro/UI)
# ---------------------------------------------------------------------------
ensure_base_tools() {
  if (( SKIP_PACKAGES )); then
    say "  ${C_DIM}Skipped the system update + gum/terminus-font (--skip-packages).${R}"
    if command -v gum >/dev/null 2>&1 && (( TTY )) && [[ $COLOR_MODE != none ]]; then
      HAVE_GUM=1
      USE_GUM=1
    fi
    log "base tools skipped (--skip-packages); gum available: $HAVE_GUM, using gum UI: $USE_GUM"
    return 0
  fi
  if (( ! DRY_RUN )); then
    say "  ${C_DIM}First: update the system and install gum + terminus-font (this can take a few minutes).${R}"
    say ""
  fi
  run_step "Updating system and installing gum + terminus-font" \
    sudo pacman -Syu --noconfirm --needed gum terminus-font \
    || die "System update failed (see $LOG_FILE)."
  hash -r 2>/dev/null || true
  if (( ! DRY_RUN )) && command -v gum >/dev/null 2>&1; then
    HAVE_GUM=1
  fi
  if (( HAVE_GUM && TTY )) && [[ $COLOR_MODE != none ]]; then
    USE_GUM=1
  fi
  log "gum available: $HAVE_GUM, using gum UI: $USE_GUM"
}

# ---------------------------------------------------------------------------
# optional extras
# ---------------------------------------------------------------------------
ask_sddm_resolution() {
  local ans=""
  SDDM_BG="Backgrounds/cynix-aurora-1920x1080.png"
  SDDM_RES="1080p"
  SDDM_W=1920
  SDDM_H=1080
  if (( ASSUME_YES || ! TTY )); then
    return 0
  fi
  # Keep this prompt on the bottom line too (also after gum confirm).
  printf '\e[%d;1H\e[2K' "$TERM_ROWS"
  printf '  %s%s%s SDDM wallpaper resolution: %s[1]%s 1080p (1920x1080)  %s[2]%s 1440p (2560x1440) %s[1]%s ' \
    "$C_ACC" "$BULLET" "$R" "$C_BOLD" "$R" "$C_BOLD" "$R" "$C_DIM" "$R"
  read -r ans || true
  case "$ans" in
    2|1440|1440p|*x1440)
      SDDM_RES="1440p"
      SDDM_BG="Backgrounds/cynix-aurora-2560x1440.png"
      SDDM_W=2560
      SDDM_H=1440
      ;;
    *)
      SDDM_RES="1080p"
      SDDM_BG="Backgrounds/cynix-aurora-1920x1080.png"
      SDDM_W=1920
      SDDM_H=1080
      ;;
  esac
}

ask_aur_helper() {
  local ans=""
  AUR_HELPER="yay"
  if (( ASSUME_YES || ! TTY )); then
    return 0
  fi
  printf '\e[%d;1H\e[2K' "$TERM_ROWS"
  if (( USE_GUM )); then
    ans=$(gum choose --header "Choose an AUR helper" "yay" "paru" 2>/dev/null) || ans="yay"
    case "$ans" in
      paru|PARU) AUR_HELPER="paru" ;;
      *)         AUR_HELPER="yay" ;;
    esac
  else
    printf '  %s%s%s AUR helper: %s[1]%s yay  %s[2]%s paru %s[1]%s ' \
      "$C_ACC" "$BULLET" "$R" "$C_BOLD" "$R" "$C_BOLD" "$R" "$C_DIM" "$R"
    read -r ans || true
    case "$ans" in
      2|paru|PARU) AUR_HELPER="paru" ;;
      *)           AUR_HELPER="yay" ;;
    esac
  fi
}

ask_brave() {
  local ans=""
  INSTALL_BRAVE=0
  if (( ASSUME_YES || ! TTY )); then
    return 0
  fi
  printf '\e[%d;1H\e[2K' "$TERM_ROWS"
  if (( USE_GUM )); then
    if gum confirm --default=false --affirmative "Yes, Install Brave" --negative "No, Skip Brave" \
      "Install the Brave browser and brave-debloater (brave-bin from the AUR)?"; then
      INSTALL_BRAVE=1
    fi
  else
    printf '  %s%s%s Install Brave + brave-debloater (brave-bin from the AUR)? %s[y/N]%s ' \
      "$C_ACC" "$BULLET" "$R" "$C_DIM" "$R"
    read -r ans || true
    case "$ans" in
      y*|Y*) INSTALL_BRAVE=1 ;;
      *)     INSTALL_BRAVE=0 ;;
    esac
  fi
}

choose_extras() {
  INSTALL_SDDM=0
  INSTALL_BRAVE=0
  AUR_HELPER="yay"
  local ask_sddm=0 ask_brave=0
  if (( SKIP_PACKAGES )); then
    log "extras: skipped because --skip-packages"
    return 0
  fi
  if (( SKIP_SDDM )); then
    log "sddm: skipped by --skip-sddm"
  elif [[ ! -d $REPO_DIR/sddm/sugar-candy || ! -f $REPO_DIR/sddm/sddm.conf ]]; then
    warn "SDDM theme files are missing from the repo; skipping SDDM."
  else
    ask_sddm=1
  fi
  # The browser question is only asked during a real install, never dry-run.
  if (( ! DRY_RUN )); then
    ask_brave=1
  fi

  section "02" "Optional extras"
  if (( ask_sddm )); then
    say "  $BULLET SDDM Sugar Candy login theme + /etc/sddm.conf (enables SDDM)"
  fi
  say "  $BULLET AUR helper: choose yay or paru (installed after SDDM)"
  if (( ask_brave )); then
    say "  $BULLET Brave browser + brave-debloater (optional, installed through your AUR helper)"
  else
    say "  $BULLET Brave browser: the install prompt runs only in a real install (not dry-run)."
  fi
  say ""

  if (( ASSUME_YES )); then
    if (( ask_sddm )); then INSTALL_SDDM=1; fi
    AUR_HELPER="yay"
    return 0
  fi
  if (( ! TTY )); then
    return 0
  fi

  # Ask at the bottom line; restore the dashboard once when all answers are in.
  pause_pinned
  if (( ask_sddm )); then
    if (( USE_GUM )); then
      if gum confirm --default=true --affirmative "Install SDDM theme" --negative "Skip it" \
        "Install the SDDM Sugar Candy login theme and enable SDDM?"; then
        INSTALL_SDDM=1
        ask_sddm_resolution
      fi
    else
      local ans=""
      printf '\e[%d;1H\e[2K' "$TERM_ROWS"
      printf '  %s%s%s Install the SDDM Sugar Candy login theme and enable SDDM? %s[Y/n]%s ' \
        "$C_ACC" "$BULLET" "$R" "$C_DIM" "$R"
      read -r ans || true
      case "$ans" in
        n*|N*) INSTALL_SDDM=0 ;;
        *)     INSTALL_SDDM=1 ;;
      esac
      if (( INSTALL_SDDM )); then
        ask_sddm_resolution
      fi
    fi
  fi
  ask_aur_helper
  if (( ask_brave )); then
    ask_brave
  fi
  restore_pinned
  log "sddm selected: $INSTALL_SDDM resolution: $SDDM_RES aur helper: $AUR_HELPER brave selected: $INSTALL_BRAVE"
}

# ---------------------------------------------------------------------------
# packages
# ---------------------------------------------------------------------------
install_packages() {
  if (( SKIP_PACKAGES )); then
    section "03" "Packages"
    say "  ${C_DIM}Skipped (--skip-packages).${R}"
    progress_advance "Packages skipped" 7
    return 0
  fi
  section "03" "Packages"
  run_step_soft "Installing the Hyprland stack" sudo pacman -S --needed --noconfirm \
    hyprland xdg-desktop-portal-hyprland hyprpaper hypridle hyprlock hyprpolkitagent polkit \
    waybar mako rofi
  progress_advance "Hyprland stack ready"
  run_step_soft "Installing terminal, shell and editors" sudo pacman -S --needed --noconfirm \
    kitty fish starship fastfetch neovim btop
  progress_advance "Terminal & editors ready"
  run_step_soft "Installing desktop tools (Thunar, XDG folders, GTK theme)" \
    sudo pacman -S --needed --noconfirm \
    thunar thunar-volman tumbler gvfs gvfs-mtp gvfs-gphoto2 ffmpegthumbnailer \
    libgsf poppler-glib xdg-utils xdg-user-dirs xdg-user-dirs-gtk \
    xdg-desktop-portal-gtk adw-gtk-theme gsettings-desktop-schemas \
    networkmanager power-profiles-daemon wireplumber pavucontrol qt5ct qt6ct \
    cliphist wl-clipboard grim slurp matugen imagemagick
  progress_advance "Desktop tools ready"
  run_step_soft "Installing fonts and icon theme" sudo pacman -S --needed --noconfirm \
    noto-fonts noto-fonts-emoji noto-fonts-cjk ttf-liberation ttf-dejavu \
    ttf-jetbrains-mono-nerd papirus-icon-theme capitaine-cursors
  progress_advance "Fonts & icons ready"
  if (( INSTALL_SDDM )); then
    # Sugar Candy is a Qt5/QML theme: SDDM 0.21 needs the Qt5 greeter bits
    # (qt5-declarative) and the QML modules it imports (Quick Controls 2,
    # Graphical Effects, SVG), plus Noto Sans for the theme font.
    run_step_soft "Installing SDDM and Sugar Candy's Qt5 dependencies" \
      sudo pacman -S --needed --noconfirm \
      sddm qt5-declarative qt5-graphicaleffects qt5-quickcontrols2 qt5-svg noto-fonts
    progress_advance "SDDM ready"
  else
    progress_advance "SDDM skipped"
  fi
  local helper_pkg="${AUR_HELPER}-bin"
  run_step_soft "Installing the $AUR_HELPER AUR helper ($helper_pkg)" \
    bash -c 'set -e
      helper=$1
      pkg=$2
      if command -v "$helper" >/dev/null 2>&1; then exit 0; fi
      sudo pacman -S --needed --noconfirm base-devel git
      tmp=$(mktemp -d)
      trap '\''rm -rf "$tmp"'\'' EXIT
      git clone --depth=1 "https://aur.archlinux.org/${pkg}.git" "$tmp/$pkg"
      cd "$tmp/$pkg"
      makepkg -si --noconfirm' _ "$AUR_HELPER" "$helper_pkg"
  progress_advance "$AUR_HELPER ready"
  if (( INSTALL_BRAVE )); then
    run_step_soft "Installing Brave and brave-debloater via $AUR_HELPER" \
      bash -c 'set -e
        "$1" -S --needed --noconfirm brave-bin brave-debloater' _ "$AUR_HELPER"
    progress_advance "Brave ready"
  else
    progress_advance "Brave skipped"
  fi
}

# ---------------------------------------------------------------------------
# backup + deploy
# ---------------------------------------------------------------------------
setup_xdg_dirs() {
  local d
  if command -v xdg-user-dirs-update >/dev/null 2>&1; then
    xdg-user-dirs-update --force >/dev/null 2>&1 || xdg-user-dirs-update >/dev/null 2>&1 || true
  fi
  # Always create the standard folders too, even when --skip-packages left
  # xdg-user-dirs unavailable or an older user-dirs.dirs did not list them.
  for d in Desktop Documents Downloads Music Pictures Public Templates Videos; do
    mkdir -p "$HOME/$d"
  done
  if [[ ! -f $HOME/.config/user-dirs.dirs ]]; then
    mkdir -p "$HOME/.config"
    cat >"$HOME/.config/user-dirs.dirs" <<'EOF'
# This file is written by install.sh (xdg-user-dirs)
XDG_DESKTOP_DIR="$HOME/Desktop"
XDG_DOWNLOAD_DIR="$HOME/Downloads"
XDG_TEMPLATES_DIR="$HOME/Templates"
XDG_PUBLICSHARE_DIR="$HOME/Public"
XDG_DOCUMENTS_DIR="$HOME/Documents"
XDG_MUSIC_DIR="$HOME/Music"
XDG_PICTURES_DIR="$HOME/Pictures"
XDG_VIDEOS_DIR="$HOME/Videos"
EOF
  fi
  mkdir -p "$HOME/Pictures/wallpapers" "$HOME/Pictures/Screenshots"
}

setup_gtk_theme() {
  local d file
  for d in gtk-3.0 gtk-4.0; do
    file="$HOME/.config/$d/settings.ini"
    if [[ ! -f $file ]]; then
      mkdir -p "$HOME/.config/$d"
      cat >"$file" <<'EOF'
[Settings]
gtk-theme-name=adw-gtk3-dark
gtk-icon-theme-name=Papirus-Dark
gtk-font-name=Adwaita Sans 11
gtk-cursor-theme-name=capitaine-cursors-light
gtk-cursor-theme-size=16
gtk-application-prefer-dark-theme=1
EOF
    fi
  done
  # Thunar is GTK3: also store the theme in GSettings/dconf so it picks the
  # dark adw-gtk3 theme, Papirus-Dark icons and the Solace cursor.
  if command -v gsettings >/dev/null 2>&1; then
    local gs='gsettings set org.gnome.desktop.interface gtk-theme "adw-gtk3-dark"; gsettings set org.gnome.desktop.interface icon-theme "Papirus-Dark"; gsettings set org.gnome.desktop.interface cursor-theme "capitaine-cursors-light"; gsettings set org.gnome.desktop.interface cursor-size 16; gsettings set org.gnome.desktop.interface color-scheme "prefer-dark"; gsettings set org.gnome.desktop.interface font-name "Adwaita Sans 11"'
    if [[ -n ${DBUS_SESSION_BUS_ADDRESS:-} ]] || ! command -v dbus-run-session >/dev/null 2>&1; then
      bash -c "$gs" >/dev/null 2>&1 || true
    else
      dbus-run-session -- bash -c "$gs" >/dev/null 2>&1 || true
    fi
  fi
}
export -f setup_xdg_dirs setup_gtk_theme

deploy() {
  section "04" "Installing Solace"
  local src="" base="" target="" f=""
  local -a rels=()

  for src in "$REPO_DIR"/.config/*; do
    base=${src##*/}
    target="$HOME/.config/$base"
    if [[ -e $target || -L $target ]]; then
      rels+=(".config/$base")
    fi
  done

  if (( ${#rels[@]} > 0 )); then
    if (( DRY_RUN )); then
      printf '  %s%s%s Back up %d existing config target(s)\n' "$C_ACC" "$DRY_MARK" "$R" "${#rels[@]}"
      printf '      %s%s %s/solace-backup-%s.tar.gz%s\n' "$C_DIM" "$ARROW" "$BACKUP_DIR" "$STAMP" "$R"
    else
      mkdir -p "$BACKUP_DIR"
      local archive="$BACKUP_DIR/solace-backup-$STAMP.tar.gz"
      if tar -czf "$archive" -C "$HOME" "${rels[@]}"; then
        BACKUP_ARCHIVE=$archive
        ok "Backed up ${#rels[@]} existing config target(s)"
        printf '      %s%s %s%s\n' "$C_DIM" "$ARROW" "$archive" "$R"
      else
        die "Backup failed; your configs were not touched."
      fi
    fi
  else
    ok "No existing config targets to back up"
  fi
  progress_advance "Configs backed up"

  for src in "$REPO_DIR"/.config/*; do
    base=${src##*/}
    target="$HOME/.config/$base"
    if (( DRY_RUN )); then
      printf '  %s%s%s %s%s%s %s%s %s%s%s\n' \
        "$C_ACC" "$DRY_MARK" "$R" "$C_BOLD" "$base" "$R" "$C_DIM" "$ARROW" "$target" "$R"
    else
      mkdir -p "$HOME/.config"
      rm -rf -- "$target"
      cp -a -- "$src" "$target" || die "Failed to install $target"
    fi
  done
  if (( ! DRY_RUN )); then
    ok "Solace configs installed to ~/.config"
  fi
  progress_advance "Solace configs installed"

  run_step "Creating XDG user folders (Documents, Downloads, ...)" setup_xdg_dirs \
    || die "Failed to create the XDG user folders (see $LOG_FILE)."
  run_step "Applying the dark Thunar/GTK theme" setup_gtk_theme \
    || die "Failed to apply the Thunar/GTK theme (see $LOG_FILE)."
  run_step "Copying wallpapers to ~/Pictures/wallpapers" \
    bash -c 'mkdir -p "$1" && cp -an "$2"/. "$1"/' _ "$HOME/Pictures/wallpapers" "$REPO_DIR/wallpapers" \
    || die "Failed to copy wallpapers (see $LOG_FILE)."
  run_step "Making Hyprland helper scripts executable" \
    bash -c 'chmod +x "$1"/.config/hypr/*.sh' _ "$HOME" \
    || die "Failed to chmod helper scripts (see $LOG_FILE)."
  run_step "Setting the default wallpaper (Fuji-Dark.png)" \
    bash -c 'set -e
      wall="$1/Pictures/wallpapers/Fuji-Dark.png"
      if [[ ! -f $wall ]]; then
        wall=$(find "$1/Pictures/wallpapers" -maxdepth 1 -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" \) | sort | head -n 1)
      fi
      [[ -n $wall && -f $wall ]]
      printf "splash = false\nwallpaper {\n    monitor =\n    path = %s\n    fit_mode = cover\n}\n" "$wall" > "$1/.config/hypr/hyprpaper.conf"
      "$1/.config/hypr/colors.sh" "$wall" >/dev/null 2>&1 || true' _ "$HOME" \
    || warn "Could not set the default wallpaper; pick one with Super+W after first boot."
  run_step "Creating ~/Pictures/Screenshots" mkdir -p "$HOME/Pictures/Screenshots" \
    || die "Failed to create ~/Pictures/Screenshots (see $LOG_FILE)."
  progress_advance "Wallpapers & helpers ready"

  if (( INSTALL_SDDM )); then
    if (( ! DRY_RUN )); then
      for f in /etc/sddm.conf /etc/sddm.conf.d/theme.conf; do
        if [[ -f $f ]]; then
          mkdir -p "$BACKUP_DIR"
          sudo cp -a "$f" "$BACKUP_DIR/$(basename "$f")-$STAMP" \
            || warn "Could not back up $f"
        fi
      done
    fi
    run_step "Installing the Sugar Candy SDDM theme" \
      sudo bash -c 'rm -rf /usr/share/sddm/themes/sugar-candy && mkdir -p /usr/share/sddm/themes && cp -a "$1" /usr/share/sddm/themes/sugar-candy && chown -R root:root /usr/share/sddm/themes/sugar-candy && chmod -R a+rX /usr/share/sddm/themes/sugar-candy' \
      _ "$REPO_DIR/sddm/sugar-candy" \
      || die "Failed to install the SDDM theme (see $LOG_FILE)."
    # Sugar Candy uses ScreenWidth/ScreenHeight for its root QML item, so they
    # must match the chosen resolution or the login screen renders at the
    # repo's 1366x768 default.
    run_step "Setting SDDM wallpaper and screen size ($SDDM_RES)" \
      sudo sed -i \
      -e "s|^Background=.*|Background=\"$SDDM_BG\"|" \
      -e "s|^ScreenWidth=.*|ScreenWidth=\"$SDDM_W\"|" \
      -e "s|^ScreenHeight=.*|ScreenHeight=\"$SDDM_H\"|" \
      /usr/share/sddm/themes/sugar-candy/theme.conf \
      || die "Failed to set the SDDM wallpaper/screen size (see $LOG_FILE)."
    run_step "Installing /etc/sddm.conf.d/theme.conf" \
      sudo install -Dm644 "$REPO_DIR/sddm/sddm.conf" /etc/sddm.conf.d/theme.conf \
      || die "Failed to install /etc/sddm.conf.d/theme.conf (see $LOG_FILE)."
    run_step "Installing /etc/sddm.conf" \
      sudo install -Dm644 "$REPO_DIR/sddm/sddm.conf" /etc/sddm.conf \
      || die "Failed to install /etc/sddm.conf (see $LOG_FILE)."
    progress_advance "SDDM theme installed"
  else
    progress_advance "SDDM theme skipped"
  fi
}

# ---------------------------------------------------------------------------
# services
# ---------------------------------------------------------------------------
enable_service() {
  local title=$1
  local unit=$2
  local mode=${3:-}
  local -a cmd=(sudo systemctl enable)
  if [[ $mode == now ]]; then
    cmd+=(--now)
  elif [[ $mode == force ]]; then
    cmd+=(--force)
  fi
  cmd+=("$unit")

  if (( DRY_RUN )); then
    run_step "$title" "${cmd[@]}"
    return 0
  fi
  if ! systemctl list-unit-files --no-legend "$unit" 2>/dev/null | grep -q "^$unit"; then
    warn "$title skipped: $unit was not found"
    return 0
  fi
  if run_step "$title" "${cmd[@]}"; then
    return 0
  fi
  warn "$title failed; see $LOG_FILE"
  return 0
}

services() {
  section "05" "Services"
  if (( INSTALL_SDDM )); then
    # --force replaces any conflicting display-manager.service symlink.
    enable_service "Enabling SDDM" sddm.service force
    run_step "Setting graphical.target as the default boot target (SDDM)" \
      sudo systemctl set-default graphical.target \
      || warn "Could not set graphical.target as the default boot target"
  fi
  enable_service "Enabling and starting NetworkManager" NetworkManager.service now
  enable_service "Enabling and starting power-profiles-daemon" power-profiles-daemon.service now
  progress_advance "Services enabled"
}

# ---------------------------------------------------------------------------
# final keyboard-layout question
# ---------------------------------------------------------------------------
ask_keyboard_layout() {
  KEYBOARD_LAYOUT=""
  KEYBOARD_SDDM=0
  KEYBOARD_HYPR=0
  if (( ASSUME_YES || ! TTY || DRY_RUN )); then
    return 0
  fi

  say ""
  if (( USE_GUM )); then
    if gum confirm --default=false --affirmative "Yes" --negative "No" \
      "Configure the keyboard layout for SDDM?"; then
      KEYBOARD_SDDM=1
    fi
    if gum confirm --default=false --affirmative "Yes" --negative "No" \
      "Configure the keyboard layout for Hyprland?"; then
      KEYBOARD_HYPR=1
    fi
  else
    local ans=""
    printf '  %s%s%s Configure the keyboard layout for SDDM? %s[y/N]%s ' \
      "$C_ACC" "$BULLET" "$R" "$C_DIM" "$R"
    read -r ans || true
    case "$ans" in y*|Y*) KEYBOARD_SDDM=1 ;; esac
    printf '  %s%s%s Configure the keyboard layout for Hyprland? %s[y/N]%s ' \
      "$C_ACC" "$BULLET" "$R" "$C_DIM" "$R"
    read -r ans || true
    case "$ans" in y*|Y*) KEYBOARD_HYPR=1 ;; esac
  fi

  if (( ! KEYBOARD_SDDM && ! KEYBOARD_HYPR )); then
    return 0
  fi

  local def=""
  if command -v localectl >/dev/null 2>&1; then
    def=$(localectl status 2>/dev/null | awk -F: '/X11 Layout/ {gsub(/^[ \t]+|[ \t]+$/, "", $2); print $2; exit}')
  fi
  [[ -n $def ]] || def="us"

  local layout=""
  printf '  %s%s%s Keyboard layout code (e.g. us, fr, de, us,ara) %s[%s]%s: ' \
    "$C_ACC" "$BULLET" "$R" "$C_DIM" "$def" "$R"
  read -r layout || layout=""
  [[ -n $layout ]] || layout=$def
  if [[ ! $layout =~ ^[A-Za-z0-9]+([,_-][A-Za-z0-9]+)*$ ]]; then
    warn "Invalid keyboard layout '$layout'; leaving the keyboard layout unchanged."
    return 0
  fi
  KEYBOARD_LAYOUT=$layout

  if (( KEYBOARD_SDDM )); then
    if command -v localectl >/dev/null 2>&1; then
      if sudo localectl set-x11-keymap "$layout"; then
        ok "SDDM keyboard layout set to $layout"
      else
        warn "Could not set the SDDM keyboard layout to $layout"
      fi
    else
      warn "localectl not found; could not set the SDDM keyboard layout"
    fi
  fi
  if (( KEYBOARD_HYPR )); then
    local file="$HOME/.config/hypr/hyprland.lua"
    if [[ -f $file ]]; then
      if sed -i -E "s|^([[:space:]]*kb_layout[[:space:]]*=[[:space:]]*\")[^\"]*(\")|\1${layout}\2|" "$file"; then
        ok "Hyprland keyboard layout set to $layout"
      else
        warn "Could not update the Hyprland keyboard layout in $file"
      fi
    else
      warn "Hyprland config not found at $file; layout not changed"
    fi
  fi
  log "keyboard layout: $layout (sddm=$KEYBOARD_SDDM hyprland=$KEYBOARD_HYPR)"
}

# ---------------------------------------------------------------------------
# summary
# ---------------------------------------------------------------------------
kv() { # $1 = label, $2 = value
  printf '  %s%-10s%s %s\n' "$C_MID" "$1" "$R" "$2"
}

finish() {
  reset_scroll
  if (( PIN_HEADER )); then
    PIN_HEADER=0
    if (( TTY )) && [[ $COLOR_MODE != none ]]; then
      clear_screen
      draw_logo
      progress_render
      printf '%s\n' "$PROGRESS_LINE"
    fi
  fi
  ask_keyboard_layout
  section "" "Finished"
  if (( DRY_RUN )); then
    printf '  %s%s%s %sDry run complete.%s Nothing on the system was changed.\n' \
      "$C_OK" "$OK_MARK" "$R" "$C_BOLD" "$R"
  elif (( INSTALL_SDDM )); then
    printf '  %s%s%s %sSolace is installed.%s Reboot and pick Hyprland at the SDDM login screen.\n' \
      "$C_OK" "$OK_MARK" "$R" "$C_BOLD" "$R"
  else
    printf '  %s%s%s %sSolace is installed.%s Reboot and start Hyprland from your login screen or TTY.\n' \
      "$C_OK" "$OK_MARK" "$R" "$C_BOLD" "$R"
  fi
  say ""
  kv "Configs" "~/.config  (Hyprland, Waybar, Rofi, Kitty, Fish, Neovim, ...)"
  kv "Folders" "~/Documents, ~/Downloads, ~/Pictures/wallpapers"
  if (( INSTALL_SDDM )); then
    kv "SDDM" "Sugar Candy login theme enabled ($SDDM_RES wallpaper)"
  fi
  kv "Wallpaper" "Fuji-Dark.png (default; Super+W to change)"
  if [[ -n $KEYBOARD_LAYOUT ]]; then
    local targets=""
    (( KEYBOARD_SDDM )) && targets+="SDDM"
    (( KEYBOARD_HYPR )) && targets+="${targets:+, }Hyprland"
    kv "Keyboard" "$KEYBOARD_LAYOUT ($targets)"
  fi
  if [[ -n $BACKUP_ARCHIVE && -f $BACKUP_ARCHIVE ]]; then
    kv "Backup" "$BACKUP_ARCHIVE"
    kv "Restore" "tar -xzf '$BACKUP_ARCHIVE' -C \"\$HOME\""
  fi
  if (( ! DRY_RUN )); then
    kv "Log" "$LOG_FILE"
  fi
  say ""
  say "  ${C_LIGHT}${C_BOLD}Next steps${R}"
  say "    ${C_ACC}${BULLET}${R} Press ${C_BOLD}Super+W${R} to change the wallpaper; colors are pre-generated for the default Fuji-Dark.png."
  say "    ${C_ACC}${BULLET}${R} ${C_BOLD}Super+Return${R} opens Rofi, ${C_BOLD}Super+T${R} opens Kitty, ${C_BOLD}Super+E${R} opens Thunar."
  if [[ -n $KEYBOARD_LAYOUT ]]; then
    say "    ${C_ACC}${BULLET}${R} Keyboard layout is ${C_BOLD}$KEYBOARD_LAYOUT${R}; keybinds live in ~/.config/hypr/hyprland.lua."
  else
    say "    ${C_ACC}${BULLET}${R} Keybinds live in ~/.config/hypr/hyprland.lua (default layout: AZERTY / fr)."
  fi
  if (( INSTALL_BRAVE )); then
    say "    ${C_ACC}${BULLET}${R} ${C_BOLD}Super+B${R} opens Brave."
  else
    say "    ${C_ACC}${BULLET}${R} Super+B expects Brave; install it later if you want that keybind to work."
  fi
  say ""
  if (( DRY_RUN || ASSUME_YES || ! TTY )); then
    return 0
  fi
  local ans=""
  if (( USE_GUM )); then
    if gum confirm --default=false \
      --affirmative "Yes, Reboot" --negative "No, I'll reboot later" \
      "Reboot your PC now?"; then
      sudo reboot
    fi
  else
    printf "  %s%s%s Reboot your PC now?  %s[1]%s Yes, Reboot  %s[2]%s No, I'll reboot later  %s[2]%s " \
      "$C_ACC" "$BULLET" "$R" "$C_BOLD" "$R" "$C_BOLD" "$R" "$C_DIM" "$R"
    read -r ans || true
    case "$ans" in
      y*|Y*|1|yes|YES|reboot|REBOOT) sudo reboot ;;
      *) : ;;
    esac
  fi
}

# ---------------------------------------------------------------------------
# lifecycle
# ---------------------------------------------------------------------------
cleanup() {
  local rc=$?
  if (( SCROLL_ACTIVE )); then
    printf '\e[r' 2>/dev/null || true
    SCROLL_ACTIVE=0
  fi
  PIN_PAUSED=0
  if (( SUDO_KEEPALIVE_PID > 0 )); then
    kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
  fi
  return "$rc"
}

on_err() {
  local rc=$?
  # die() already reported; or the intro subshell / Ctrl+C is exiting.
  if (( DIED || INTRO_ACTIVE || rc == 130 )); then
    trap - ERR
    exit "$rc"
  fi
  die "Unexpected error (exit $rc) at line $1: $2"
}

on_int() {
  DIED=1
  if (( TTY )); then stty echo 2>/dev/null || true; fi
  if (( ! CANCELLED_MSG )); then
    CANCELLED_MSG=1
    printf '\n  %s%s%s\n' "$C_MID" "Install cancelled." "$R"
  fi
  exit 130
}

trap cleanup EXIT
trap 'on_err "$LINENO" "$BASH_COMMAND"' ERR
trap on_int INT
trap 'exit 143' TERM

# ============================================================================
#  Embedded intro.sh — verbatim copy, wrapped in run_intro() and executed in a
#  subshell so its set -u, traps, exit calls and variable names stay isolated.
# ============================================================================
run_intro() {
  set +Ee
  set +u
#!/usr/bin/env bash
# ============================================================================
#  intro.sh — CYNIX rice install greeting
#
#  Plays a short pure-bash intro before the installer's menus:
#    1. "welcome to the installer, <you>" wipes in and a sheen sweeps it (~1 s)
#    2. the SOLACE wordmark wipes in with a dark -> light -> dark blue
#       gradient and a diagonal sheen sweeps across it and returns
#    3. "* Lightweight · Blazing Fast · High-End Feel *" types on, then a spinner and
#       blue progress bar run "warming up the rice" up to 100% / "ready"
#    4. "press any key to start" pulses below the tagline until a key is hit
#
#  Runtime deps: bash 5 + coreutils (stty, wc, id, cat). No external info
#  tools, no python, no tput/figlet.
#
#  Usage:  ./intro.sh [options]
#    --fast            halve all animation delays (for tests / impatient runs)
#    --static          skip the animation, print the banner and exit
#    --no-alt-screen   draw on the main screen instead of the alternate screen
#    --no-color        disable color (plain static output)
#    -h, --help        show this help
#
#  Env:
#    NO_COLOR=1        plain static output
#
#  Exit codes: 0 = key pressed / static fallback, 130 = Ctrl+C,
#              143 = SIGTERM, 129 = SIGHUP, 2 = bad usage.
#
#  Hook it into install.sh with:
#      "$(dirname "$0")/intro.sh" || exit $?
# ============================================================================

set -u

# --- options ----------------------------------------------------------------
FAST=0
FORCE_STATIC=0
USE_ALT=1
NO_COLOR_OPT=0

usage() {
  cat <<'EOF'
Usage: intro.sh [options]

  --fast            halve all animation delays
  --static          skip the animation, print the banner
  --no-alt-screen   draw on the main screen instead of the alternate screen
  --no-color        disable color (plain static output)
  -h, --help        show this help

Env: NO_COLOR=1
EOF
}

while (( $# )); do
  case "$1" in
    --fast)          FAST=1 ;;
    --static)        FORCE_STATIC=1 ;;
    --no-alt-screen) USE_ALT=0 ;;
    --no-color)      NO_COLOR_OPT=1 ;;
    -h|--help)       usage; exit 0 ;;
    *)               printf 'intro.sh: unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

# UTF-8 mode so ${line:col:1} slices characters, not bytes.
export LC_ALL=C.UTF-8

# --- logo art (reference wordmark + console-safe fallback) ------------------
# LOGO_SM is the exact 33x5 reference art: half blocks, small squares and dots.
# LOGO_MD (2x, 66x10) and LOGO_XL (3x, 99x15) are pixel-scaled from that same
# art, with the little dot accents preserved. Regular terminals draw these.
#
# The Terminus ter-128b Linux console font (14x28) lacks half blocks and U+25AA
# (▀ ▄ ▌ ▐ ▪), so on the bare Linux console the script uses CLOGO_MD/CLOGO_XL:
# the same wordmark rendered with full blocks plus U+25A0/U+2022 dots and
# spaces -- glyphs present in ter-128b, VGA 8x16 and CP437.

mapfile -t LOGO_XL <<'LOGO'
                                          █▌                                                       
   ▄▄▄▄▄▄    •                      ▄▄▄▄▄▄█▌          ▄▄▄▄▄▄▄▄▄ •       ▄▄▄▄▄▄ •    ▄▄▄▄▄▄▄▄▄      
▪  ██████                           ███████▌          █████████         ██████      █████████   ▪  
 ▐████   ███                        ██████          ▐████   ██████    ▐████   █▌    ███      ███   
 ▐████   ▀▀▀       ■                ██████ •        ▐████   ▀▀▀███    ▐████   █▌  ■ ▀▀▀▄▄▄   ▀▀▀ • 
 ▐████      ▪                       ██████          ▐████      ███    ▐████   █▌       ███▪        
   ████████████         ██████      ██████            ████████████   ██████          ▐███████      
▄▄▄▀▀▀▀▀▀▀▀▀███▄▄▄   ▄▄▄███▀▀▀▄▄▄   ██████ ■       ▄▄▄███▀▀▀▀▀▀███   ██████   ▄▄▄▄▄▄ ▐█▀▀▀▀▀▀ ■ ▄▄▄
███         ██████   ██████   ███   ██████         ██████      ███   ██████   ██████ ▐█         ███
 ▐████       ▐████ ▐█████▌     ▐██▌  ▐█████▌  ▐██▌  ▐████       ▐██▌  ▐███████████▌  ▐████      █▌ 
 ▐████▄▄▄ ■  ▐████ ▐█████▌     ▐██▌  ▐█████▌  ▐██▌  ▐████    ■  ▐██▌  ▐███████████▌  ▐████▄▄▄▄▄▄█▌ 
 ▐███████    ▐████ ▐█████▌ ▪   ▐██▌  ▐█████▌  ▐██▌  ▐████       ▐██▌  ▐███████████▌  ▐███████████▌ 
   ████████████      ██████   ███      █████████      ███      ███      █████████      █████████   
   ▀▀▀▀▀▀▀▀▀▀▀▀      ▀▀▀███▄▄▄▀▀▀ ■    ▀▀▀▀▀▀▀▀▀      ▀▀▀      ▀▀▀    • ▀▀▀▀▀▀▀▀▀      ▀▀▀▀▀▀▀▀▀   
                        ██████      ▪                                                              
LOGO

mapfile -t LOGO_MD <<'LOGO'
                            █                                     
▪ ████  •               █████       ██████•     ████•   ██████  ▪ 
 ███  ██     ■          ████ •     ███  ████   ███  █  ■██    ██  
 ███    ▪               ████       ███    ██   ███  █     ██▪   • 
  ████████      ████    ████ ■      ████████  ████       █████ ■  
██      ████  ████  ██  ████      ████    ██  ████  ████ █      ██
 ███   ■ ███ ████    ██  ████  ██  ███   ■ ██  ████████  ███    █ 
 █████   ███ ████ ▪  ██  ████  ██  ███     ██  ████████  ████████ 
  ████████    ████  ██ ■  ██████    ██    ██    ██████    ██████  
                ████    ▪                     •                   
LOGO

mapfile -t LOGO_SM <<'LOGO'
.▄▄ ·       ▄▄▌   ▄▄▄·  ▄▄· ▄▄▄ .
▐█ ▀. ▪     ██•  ▐█ ▀█ ▐█ ▌▪▀▄.▀·
▄▀▀▀█▄ ▄█▀▄ ██▪  ▄█▀▀█ ██ ▄▄▐▀▀▪▄
▐█▄▪▐█▐█▌.▐▌▐█▌▐▌▐█ ▪▐▌▐███▌▐█▄▄▌
 ▀▀▀▀  ▀█▄▀▪.▀▀▀  ▀  ▀ ·▀▀▀  ▀▀▀ 
LOGO

mapfile -t CLOGO_XL <<'LOGO'
                                          ██                                                       
   ██████    •                      ████████          █████████ •       ██████ •    █████████      
■  ██████                           ████████          █████████         ██████      █████████   ■  
 █████   ███                        ██████          █████   ██████    █████   ██    ███      ███   
 █████   ███       ■                ██████ •        █████   ██████    █████   ██  ■ ██████   ███ • 
 █████      ■                       ██████          █████      ███    █████   ██       ███■        
   ████████████         ██████      ██████            ████████████   ██████          ████████      
██████████████████   ████████████   ██████ ■       ███████████████   ██████   ██████ ████████ ■ ███
███         ██████   ██████   ███   ██████         ██████      ███   ██████   ██████ ██         ███
 █████       █████ ███████     ████  ███████  ████  █████       ████  █████████████  █████      ██ 
 ████████ ■  █████ ███████     ████  ███████  ████  █████    ■  ████  █████████████  █████████████ 
 ████████    █████ ███████ ■   ████  ███████  ████  █████       ████  █████████████  █████████████ 
   ████████████      ██████   ███      █████████      ███      ███      █████████      █████████   
   ████████████      ████████████ ■    █████████      ███      ███    • █████████      █████████   
                        ██████      ■                                                              
LOGO

mapfile -t CLOGO_MD <<'LOGO'
                            █                                     
■ ████  •               █████       ██████•     ████•   ██████  ■ 
 ███  ██     ■          ████ •     ███  ████   ███  █  ■██    ██  
 ███    ■               ████       ███    ██   ███  █     ██■   • 
  ████████      ████    ████ ■      ████████  ████       █████ ■  
██      ████  ████  ██  ████      ████    ██  ████  ████ █      ██
 ███   ■ ███ ████    ██  ████  ██  ███   ■ ██  ████████  ███    █ 
 █████   ███ ████ ■  ██  ████  ██  ███     ██  ████████  ████████ 
  ████████    ████  ██ ■  ██████    ██    ██    ██████    ██████  
                ████    ■                     •                   
LOGO

LOGO_KIND=regular
# Single-byte ASCII token per logo glyph so C-locale slicing stays O(1) without
# splitting UTF-8 multibyte glyphs; the tokens are decoded when frames are built.
declare -a LOGO_ENC=() LOGO_CUP=()
set_logo() {
  local line enc
  local size=${1:-sm}
  case $size in xl|md|sm) ;; *) size=sm ;; esac
  if [[ ${LOGO_KIND:-regular} == console && $size != sm ]]; then
    case $size in
      xl) LOGO_LINES=("${CLOGO_XL[@]}"); LOGO_SIZE=xl; WIPE_STEP=3; SHEEN_STEP=3 ;;
      md) LOGO_LINES=("${CLOGO_MD[@]}"); LOGO_SIZE=md; WIPE_STEP=2; SHEEN_STEP=2 ;;
    esac
  else
    LOGO_KIND=regular
    case $size in
      xl) LOGO_LINES=("${LOGO_XL[@]}"); LOGO_SIZE=xl; WIPE_STEP=3; SHEEN_STEP=3 ;;
      md) LOGO_LINES=("${LOGO_MD[@]}"); LOGO_SIZE=md; WIPE_STEP=2; SHEEN_STEP=2 ;;
      *)  LOGO_LINES=("${LOGO_SM[@]}"); LOGO_SIZE=sm; WIPE_STEP=1; SHEEN_STEP=1 ;;
    esac
  fi
  LOGO_H=${#LOGO_LINES[@]}
  LOGO_W=${#LOGO_LINES[0]}
  LOGO_ENC=()
  local LC_ALL=C
  for line in "${LOGO_LINES[@]}"; do
    enc=$line
    enc=${enc//█/B}
    enc=${enc//▀/T}
    enc=${enc//▄/D}
    enc=${enc//▌/L}
    enc=${enc//▐/R}
    enc=${enc//▪/s}
    enc=${enc//■/S}
    enc=${enc//•/o}
    enc=${enc//·/c}
    LOGO_ENC+=("$enc")
  done
  SHEEN_START=$(( -SHEEN_HALF ))
  SHEEN_END=$(( LOGO_W + (LOGO_H - 1) * SHEEN_SLANT + SHEEN_HALF ))
  SHEEN_CLEAR=$(( -SHEEN_HALF - 1 ))
}

# --- tunables ---------------------------------------------------------------
WELCOME_BASE='welcome to the installer'
WELCOME_MAX_USER=16    # longer usernames would drag out / crowd the greeting line

SHEEN_SLANT=2          # columns the logo sheen shifts per row (45 degrees on 2:1 cells)
SHEEN_HALF=2           # half width of the white band (band = 5 columns)
SHEEN_REST_TICKS=6

# Logo sizing: three sizes (SM/MD/XL) and the geometry needed to show each.
# Animation needs LOGO_W + LOGO_MARGIN_COLS columns (2 blanks per side) and
# TOP_MARGIN + LOGO_H + 3 rows (logo, tagline, status, prompt), i.e. 37x10
# for SM, 70x15 for MD and 103x20 for XL.
TOP_MARGIN=2           # blank rows above the logo (anchors the intro near the top)
LOGO_MARGIN_COLS=4
LOGO_SM_W=${#LOGO_SM[0]}; LOGO_SM_H=${#LOGO_SM[@]}
LOGO_MD_W=${#LOGO_MD[0]}; LOGO_MD_H=${#LOGO_MD[@]}
LOGO_XL_W=${#LOGO_XL[0]}; LOGO_XL_H=${#LOGO_XL[@]}

T_WELCOME=12           # ms per welcome-beat frame (wipe, sheen, rest, clear)
WELCOME_HOLD_TICKS=8   # rest frames after the greeting's sheen pass
T_WIPE=12              # ms per logo wipe-in frame
T_SHEEN=18             # ms per outbound sheen frame
T_REST=18              # ms per rest tick between sweeps
T_SHEEN_RETURN=11      # ms per faster return sweep frame
T_TYPE=15              # ms per tagline character
T_BAR=40               # ms per progress-bar step
T_READY=230            # ms hold on the "ready" line
PROMPT_PULSE_MS=600    # ms between prompt dim/bright pulses

TAG_TEXT='* Lightweight · Blazing Fast · High-End Feel *'
TAG_LEN=${#TAG_TEXT}
STATUS_MSG='warming up the rice'
MSG_W=23               # message field width (fits the 20-char message + 3 dots)
BAR_CELLS=12
STATUS_STEPS=16
STATUS_W=45            # spinner(1)+2+msg(23)+2+bar(12)+1+pct(4)
PROMPT_TEXT='press any key to start, q to quit'

set_logo sm

# Pick the logo size for the current geometry (all terminals): XL when it fits
# with side margins and the rows below it, else MD when it fits, else SM. The
# bare Linux console (TERM=linux, colored run) swaps in the console-safe art:
# XL if it fits, otherwise MD (there is no ter-128b-safe 1x version).
select_logo() {
  local want=sm
  LOGO_KIND=regular
  if (( COLS >= LOGO_XL_W + LOGO_MARGIN_COLS && ROWS >= TOP_MARGIN + LOGO_XL_H + 3 )); then
    want=xl
  elif (( COLS >= LOGO_MD_W + LOGO_MARGIN_COLS && ROWS >= TOP_MARGIN + LOGO_MD_H + 3 )); then
    want=md
  fi
  if [[ $COLOR_MODE != none && ${TERM:-} == linux ]]; then
    LOGO_KIND=console
    [[ $want == xl ]] || want=md
  fi
  set_logo "$want"
}

# --- palette (three-shade blue gradient accents on default-colored text) -----
# One hue, three shades (periwinkle blue matching the kitty accent):
#   dark   #5f87af = rgb(95,135,175)  = xterm 67  = 16-color SGR 34 (VGA slot 4)
#   mid    #87afd7 = rgb(135,175,215) = xterm 110 = 16-color SGR 94 (same as light)
#   light  #afd7ff = rgb(175,215,255) = xterm 153 = 16-color SGR 94 (VGA slot 12)
# Blue is only for the decorative pieces: the logo runs dark -> mid -> light
# in the centre -> mid -> dark; the typing cursor, spinner, filled bar cells
# and ready check use the light shade, and empty bar cells the dark shade.
# All words and numbers stay in the terminal's default foreground color
# (P_DIM uses SGR 90 to pulse the prompt dim).
C_LIGHT="" C_MID="" C_DARK="" P_DIM="" P_BRIGHT=""
P_DIM=$'\e[90m'
SPIN=(); CHECK='✓'; CURSOR='█'
# Linux console palette override (16-color TTY only): point VGA slots 4
# and 12 (blue, bright blue) at the dark and light shades while the intro runs
# and put the stock VGA colors back on exit. See apply_tty_palette / cleanup.
DARK_HEX=5f87af
LIGHT_HEX=afd7ff
TTY_PALETTE=0
PALETTE_ACTIVE=0
declare -a TAG_FRAMES=() STATUS_FRAMES=()
WELCOME_TEXT=""; WELCOME_LEN=0
WPREF=(); WSUFF=(); WELCOME_FRAMES=(); WELCOME_BASE_FRAME=""
LOGO_ROW_STR=(); LOGO_BASE_FRAME=""
FRAMES=(); DELAYS=()
LOGO_BASE_FRAME=""; TAGLINE_BASE_FRAME=""

# --- escape sequences -------------------------------------------------------
ESC=$'\e'
CSI="${ESC}["
RESET="${CSI}0m"
BOLD_WHITE="${ESC}[1m${ESC}[97m"
# printf formats reused for each logo row (one group of args per row).
WIPE_FMT='\e[%d;%dH'"${BOLD_WHITE}"'%s'"${RESET}"'\e[K'
SHEEN_FMT='\e[%d;%dH'"${BOLD_WHITE}"'%s'"${RESET}"
HIDE_CURSOR="${CSI}?25l"
SHOW_CURSOR="${CSI}?25h"
ALT_ON="${CSI}?1049h"
ALT_OFF="${CSI}?1049l"
CLEAR_SCREEN="${CSI}2J${CSI}H"

# --- runtime state ----------------------------------------------------------
IS_TTY_STDIN=0; IS_TTY_STDOUT=0
[[ -t 0 ]] && IS_TTY_STDIN=1
[[ -t 1 ]] && IS_TTY_STDOUT=1

ROWS=24; COLS=80
COLOR_MODE=none
ANIMATE=0

CLEANED=0
RESIZED=0
CURSOR_HIDDEN=0
ALT_ACTIVE=0

T_SEC="0.000"           # scratch output of t_ms()
TOP_ROW=1; LOGO_LEFT=1
TAG_ROW=6; TAG_LEFT=1
STATUS_ROW=7; STATUS_LEFT=1
PROMPT_ROW=8
WELCOME_ROW=6; WELCOME_LEFT=1
PROMPT_PAD=0
OUT=""
PHASE=welcome

# ============================================================================
#  small helpers (all fork-free unless noted)
# ============================================================================

cup() { printf -v "$1" '\e[%d;%dH' "$2" "$3"; }

t_ms() {
  local ms=$1
  (( FAST )) && ms=$(( ms / 2 ))
  (( ms < 1 )) && ms=1
  printf -v T_SEC '%d.%03d' $(( ms / 1000 )) $(( ms % 1000 ))
}

# ============================================================================
#  cleanup / signals
# ============================================================================

cleanup() {
  # Restore the Linux console palette even when the rest of cleanup already
  # ran earlier (e.g. resize -> cleanup -> run_static -> EXIT).
  if (( PALETTE_ACTIVE )); then
    restore_tty_palette
  fi
  (( CLEANED )) && return 0
  CLEANED=1
  if (( CURSOR_HIDDEN || ALT_ACTIVE )); then
    printf '%s' "$RESET" 2>/dev/null || true
    (( CURSOR_HIDDEN )) && printf '%s' "$SHOW_CURSOR" 2>/dev/null || true
    (( ALT_ACTIVE )) && printf '%s' "$ALT_OFF" 2>/dev/null || true
  fi
  return 0
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP
trap 'RESIZED=1' WINCH

# ============================================================================
#  terminal + color detection
# ============================================================================

detect_color_mode() {
  COLOR_MODE=none
  (( NO_COLOR_OPT )) && return 0
  [[ -n ${NO_COLOR:-} ]] && return 0
  [[ -z ${TERM:-} || ${TERM:-} == dumb ]] && return 0
  case "${COLORTERM:-}:${TERM:-}" in
    *truecolor*|*24bit*|*kitty*|*direct*) COLOR_MODE=true ;;
    *256color*|*256col*)                    COLOR_MODE=256 ;;
    *)                                      COLOR_MODE=16 ;;
  esac
}

term_size() {
  local r=""
  if [[ -t 0 ]]; then
    r=$(stty size 2>/dev/null) || r=""
  fi
  if [[ $r =~ ^([0-9]+)[[:space:]]+([0-9]+)$ ]]; then
    ROWS=${BASH_REMATCH[1]}
    COLS=${BASH_REMATCH[2]}
  else
    ROWS=${LINES:-24}
    COLS=${COLUMNS:-80}
  fi
  [[ $ROWS =~ ^[0-9]+$ ]] || ROWS=24
  [[ $COLS =~ ^[0-9]+$ ]] || COLS=80
  (( ROWS < 1 )) && ROWS=24
  (( COLS < 1 )) && COLS=80
}

# Minimum geometry the animation needs for the selected logo: the logo plus
# side margins and the rows for tagline, status and prompt below it.
anim_size_ok() {
  local min_cols=$(( LOGO_W + LOGO_MARGIN_COLS )) min_rows=$(( TOP_MARGIN + LOGO_H + 3 ))
  (( COLS >= min_cols && ROWS >= min_rows ))
}

# Every logo line has to be one cell per character, otherwise slicing for the
# wipe/sheen would drift from what the terminal draws. If not, stay static.
logo_widths_ok() {
  local line w
  for line in "${LOGO_LINES[@]}"; do
    (( ${#line} == LOGO_W )) || return 1
    w=$(printf '%s' "$line" | LC_ALL=C.UTF-8 wc -L 2>/dev/null) || return 1
    [[ $w == "$LOGO_W" ]] || return 1
  done
  return 0
}

# ============================================================================
#  colors
# ============================================================================

# Set a color role. Truecolor uses r g b, 256-color uses the exact xterm cube
# index, and 16-color uses a plain SGR code. All three blue shades are exact
# xterm entries (#5f87af = 67, #87afd7 = 110, #afd7ff = 153), so 256-color
# matches truecolor exactly.
set_role() { # $1 = var name, $2..$4 = r g b, $5 = 256-color index, $6 = 16-color SGR
  local name=$1 r=$2 g=$3 b=$4
  case $COLOR_MODE in
    true) printf -v "$name" '\e[38;2;%d;%d;%dm' "$r" "$g" "$b" ;;
    256)  printf -v "$name" '\e[38;5;%dm' "$5" ;;
    16)   printf -v "$name" '\e[%sm' "$6" ;;
    *)    printf -v "$name" '' ;;
  esac
}

init_colors() {
  # Three periwinkle-blue shades: the logo runs dark -> mid -> light -> mid ->
  # dark; cursor, spinner, filled bar cells and check use the light shade,
  # empty bar cells the dark shade. Text keeps the terminal's default fg.
  set_role C_LIGHT 175 215 255 153 94
  set_role C_MID   135 175 215 110 94   # 16-color: blue, never cyan (36)
  set_role C_DARK   95 135 175  67 34
  P_BRIGHT=""
  P_DIM="${ESC}[90m"

  # On a 16-color Linux console the stock blues/cyans are not this ramp, so
  # temporarily point VGA palette slots 4 (blue) and 12 (bright blue) at
  # the exact shades. Other 16-color terminals keep 34/94.
  TTY_PALETTE=0
  if [[ $COLOR_MODE == 16 && ${TERM:-} == linux ]]; then TTY_PALETTE=1; fi

  # TTY-safe spinner/check/cursor: VGA console fonts and ter-128b have no
  # Braille or U+2713; ASCII '|/-\' and U+25A0 (a CP437 square) are present
  # in every console font, so 16-color mode uses those instead.
  if [[ $COLOR_MODE == 16 ]]; then
    SPIN=('|' '/' '-' '\')
    CHECK='■'
  else
    SPIN=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    CHECK='✓'
  fi
}

# Temporarily recolor the blue/bright-blue VGA entries on the Linux
# console. The kernel's palette escape is `ESC ] P n rrggbb` (n = palette
# index, 7 hex digits total); append ST so terminals that parse OSC see a
# well-formed sequence instead of swallowing the next frame (Linux console
# ignores ST).
apply_tty_palette() {
  (( TTY_PALETTE )) || return 0
  printf '\e]P4%s\e\\\e]Pc%s\e\\' "$DARK_HEX" "$LIGHT_HEX"
  PALETTE_ACTIVE=1
}

restore_tty_palette() {
  # stock VGA: slot 4 = #0000aa blue, slot 6 = #00aaaa cyan, slot 12 = #5555ff
  printf '\e]P40000aa\e\\\e]Pc5555ff\e\\' 2>/dev/null || true
  PALETTE_ACTIVE=0
}

# ============================================================================
#  welcome beat
# ============================================================================

# "welcome to the installer, <user>" when the name is sensible, else the base.
build_welcome_text() {
  local u=${USER:-}
  if [[ -z $u ]]; then u=$(id -un 2>/dev/null || true); fi
  if [[ $u =~ ^[A-Za-z0-9._-]+$ ]] && (( ${#u} <= WELCOME_MAX_USER )); then
    WELCOME_TEXT="${WELCOME_BASE}, ${u}"
  else
    WELCOME_TEXT=$WELCOME_BASE
  fi
  WELCOME_LEN=${#WELCOME_TEXT}
}

# Frames for the greeting: default-color wipe-in with a white leading edge,
# one horizontal white sheen pass, a short rest, then a clear frame.
build_welcome_frames() {
  WELCOME_FRAMES=()
  local i k at from to fc tc frame chunk acc len=$WELCOME_LEN

  # prefix/suffix tables so each frame is a couple of concatenations
  WPREF=(); WSUFF=()
  acc=""; WPREF[0]=$acc
  for (( i=0; i<len; i++ )); do
    acc+="${WELCOME_TEXT:i:1}"
    WPREF[i + 1]=$acc
  done
  acc=""; WSUFF[len]=$acc
  for (( i=len-1; i>=0; i-- )); do
    acc="${WELCOME_TEXT:i:1}${acc}"
    WSUFF[i]=$acc
  done

  cup chunk "$WELCOME_ROW" "$WELCOME_LEFT"
  WELCOME_BASE_FRAME="${chunk}${WPREF[len]}${RESET}${CSI}K"

  # wipe-in: white leading edge walks left -> right, default text left behind
  for (( k=0; k<len; k++ )); do
    WELCOME_FRAMES+=("${chunk}${WPREF[k]}${BOLD_WHITE}${WELCOME_TEXT:k:1}${RESET}${CSI}K")
  done

  # one horizontal white sheen pass over the whole line
  for (( at=-SHEEN_HALF; at<=len + SHEEN_HALF; at++ )); do
    from=$(( at - SHEEN_HALF ))
    to=$(( at + SHEEN_HALF ))
    fc=$from; (( fc < 0 )) && fc=0
    tc=$to; (( tc >= len )) && tc=$(( len - 1 ))
    if (( fc > tc )); then
      WELCOME_FRAMES+=("$WELCOME_BASE_FRAME")
    else
      frame="${chunk}${WPREF[fc]}${BOLD_WHITE}${WELCOME_TEXT:fc:tc-fc+1}${RESET}${WSUFF[tc + 1]}${RESET}${CSI}K"
      WELCOME_FRAMES+=("$frame")
    fi
  done

  for (( i=0; i<WELCOME_HOLD_TICKS; i++ )); do
    WELCOME_FRAMES+=("$WELCOME_BASE_FRAME")
  done

  # clear the line so the logo can take over
  WELCOME_FRAMES+=("${chunk}${CSI}K")
}

# ============================================================================
#  frame composition (logo, tagline, progress bar)
# ============================================================================

# Symmetric 3-shade gradient across the logo columns: dark on the outside,
# mid on both shoulders and light in the centre. d is the column's distance
# from the centre as 0..1000; the bands are roughly thirds.
logo_gradient_color() { # $1 = column index; sets LOGO_CC
  local c=$1 n=$(( LOGO_W - 1 )) d
  if (( n <= 0 )); then LOGO_CC=$C_LIGHT; return 0; fi
  d=$(( 2 * c - n ))
  (( d < 0 )) && d=$(( -d ))
  d=$(( d * 1000 / n ))
  if (( d <= 333 )); then
    LOGO_CC=$C_LIGHT
  elif (( d <= 666 )); then
    LOGO_CC=$C_MID
  else
    LOGO_CC=$C_DARK
  fi
}

decode_logo_chunk() { # $1 = token string; sets DECODED
  local s=$1
  s=${s//B/█}
  s=${s//T/▀}
  s=${s//D/▄}
  s=${s//L/▌}
  s=${s//R/▐}
  s=${s//s/▪}
  s=${s//S/■}
  s=${s//o/•}
  s=${s//c/·}
  DECODED=$s
}

# Build the colored gradient text of every logo row. The gradient is symmetric
# dark -> mid -> light -> mid -> dark, so each row is at most five contiguous
# color bands; decode each band from the tokenized line in one pass instead of
# doing per-cell work in bash.
build_logo_rows() {
  local LC_ALL=C
  local row c start curcol st len enc chunk rowstr
  local -a r_start=() r_len=() r_col=()
  LOGO_ROW_STR=()
  start=0; curcol=""
  for (( c=0; c<LOGO_W; c++ )); do
    logo_gradient_color "$c"
    if [[ $LOGO_CC != "$curcol" ]]; then
      if (( c > start )); then
        r_start+=("$start"); r_len+=("$(( c - start ))"); r_col+=("$curcol")
      fi
      start=$c; curcol=$LOGO_CC
    fi
  done
  r_start+=("$start"); r_len+=("$(( LOGO_W - start ))"); r_col+=("$curcol")
  for (( row=0; row<LOGO_H; row++ )); do
    enc=${LOGO_ENC[row]}
    rowstr=""
    for (( c=0; c<${#r_start[@]}; c++ )); do
      st=${r_start[c]}; len=${r_len[c]}
      chunk=${enc:st:len}
      decode_logo_chunk "$chunk"
      rowstr+="${r_col[c]}${DECODED}"
    done
    LOGO_ROW_STR+=("$rowstr")
  done
}

compose_logo_base() {
  local frame="" row
  for (( row=0; row<LOGO_H; row++ )); do
    frame+="${LOGO_CUP[row]}${LOGO_ROW_STR[row]}${RESET}"
  done
  LOGO_BASE_FRAME=$frame
}

compose_wipe_frame() { # $1 = column index that carries the white leading edge
  local LC_ALL=C
  local k=$1 row enc edge overlay=""
  local -a args=()
  for (( row=0; row<LOGO_H; row++ )); do
    enc=${LOGO_ENC[row]}
    edge=${enc:k:1}
    args+=("$(( TOP_ROW + row ))" "$(( LOGO_LEFT + k ))" "$edge")
  done
  printf -v overlay "$WIPE_FMT" "${args[@]}"
  decode_logo_chunk "$overlay"
  OUT=$LOGO_BASE_FRAME$DECODED
}

compose_sheen_frame() { # $1 = sheen centre column (may be off the logo)
  local LC_ALL=C
  local centre=$1 row enc seg at fc tc overlay=""
  local num=$(( centre - SHEEN_HALF - LOGO_W + 1 ))
  local r0 r1
  # Rows whose sheen column span can intersect the logo.
  if (( num >= 0 )); then r0=$(( (num + SHEEN_SLANT - 1) / SHEEN_SLANT )); else r0=$(( -((-num) / SHEEN_SLANT) )); fi
  num=$(( centre + SHEEN_HALF ))
  if (( num >= 0 )); then r1=$(( num / SHEEN_SLANT )); else r1=$(( -((-num + SHEEN_SLANT - 1) / SHEEN_SLANT) )); fi
  (( r0 < 0 )) && r0=0
  (( r1 >= LOGO_H )) && r1=$(( LOGO_H - 1 ))
  local -a args=()
  for (( row=r0; row<=r1; row++ )); do
    at=$(( centre - row * SHEEN_SLANT ))
    fc=$(( at - SHEEN_HALF )); (( fc < 0 )) && fc=0
    tc=$(( at + SHEEN_HALF )); (( tc >= LOGO_W )) && tc=$(( LOGO_W - 1 ))
    enc=${LOGO_ENC[row]}
    seg=${enc:fc:tc-fc+1}
    args+=("$(( TOP_ROW + row ))" "$(( LOGO_LEFT + fc ))" "$seg")
  done
  if (( ${#args[@]} )); then
    printf -v overlay "$SHEEN_FMT" "${args[@]}"
    decode_logo_chunk "$overlay"
    OUT=$LOGO_BASE_FRAME$DECODED
  else
    OUT=$LOGO_BASE_FRAME
  fi
}

build_tag_frames() {
  TAG_FRAMES=()
  local k frame chunk
  cup chunk "$TAG_ROW" "$TAG_LEFT"
  TAGLINE_BASE_FRAME="${chunk}${TAG_TEXT}${RESET}${CSI}K"
  # text stays default-colored; the typing cursor block is a light-blue accent
  for (( k=1; k<TAG_LEN; k++ )); do
    frame="${chunk}${TAG_TEXT:0:k}${C_LIGHT}${CURSOR}${RESET}${CSI}K"
    TAG_FRAMES+=("$frame")
  done
  TAG_FRAMES+=("$TAGLINE_BASE_FRAME")
}

build_status_frames() {
  STATUS_FRAMES=()
  local step i frame chunk msg dots pad filled pct
  for (( step=0; step<=STATUS_STEPS; step++ )); do
    cup chunk "$STATUS_ROW" "$STATUS_LEFT"
    frame=$chunk
    frame+="${C_LIGHT}${SPIN[step % ${#SPIN[@]}]}${RESET}  "
    msg=$STATUS_MSG
    dots=$(( step % 4 ))
    for (( i=0; i<dots; i++ )); do msg+='.'; done
    printf -v pad '%*s' $(( MSG_W - ${#msg} )) ''
    # message and percentage are text (default fg); spinner/bar are accents
    frame+="${msg}${pad}${RESET}  "
    filled=$(( step * BAR_CELLS / STATUS_STEPS ))
    for (( i=0; i<BAR_CELLS; i++ )); do
      if (( i < filled )); then
        frame+="${C_LIGHT}█"
      else
        frame+="${C_DARK}░"
      fi
    done
    frame+="${RESET} "
    printf -v pct '%3d%%' $(( step * 100 / STATUS_STEPS ))
    frame+="${pct}${CSI}K"
    STATUS_FRAMES+=("$frame")
  done

  cup chunk "$STATUS_ROW" "$STATUS_LEFT"
  printf -v pad '%*s' $(( MSG_W - 5 )) ''
  frame="${chunk}${C_LIGHT}${CHECK}${RESET}  ready${pad}${RESET}  "
  for (( i=0; i<BAR_CELLS; i++ )); do frame+="${C_LIGHT}█"; done
  frame+="${RESET} 100%${CSI}K"
  STATUS_READY_FRAME=$frame
}

# ============================================================================
#  layout + timeline
# ============================================================================

compute_layout() {
  # Final block: logo + tagline(1) + blank(1) + prompt(1), anchored near the
  # top under a small margin, centered horizontally per line. LOGO_H is 5 for
  # the small art, 10 for medium, 15 for XL.
  TOP_ROW=$(( TOP_MARGIN + 1 ))
  (( TOP_ROW < 1 )) && TOP_ROW=1
  LOGO_LEFT=$(( (COLS - LOGO_W) / 2 + 1 ))
  (( LOGO_LEFT < 1 )) && LOGO_LEFT=1
  local r
  LOGO_CUP=()
  for (( r=0; r<LOGO_H; r++ )); do
    cup LOGO_CUP[r] $(( TOP_ROW + r )) "$LOGO_LEFT"
  done
  TAG_ROW=$(( TOP_ROW + LOGO_H ))
  TAG_LEFT=$(( (COLS - TAG_LEN) / 2 + 1 ))
  (( TAG_LEFT < 1 )) && TAG_LEFT=1
  STATUS_ROW=$(( TAG_ROW + 1 ))
  STATUS_LEFT=$(( (COLS - STATUS_W) / 2 + 1 ))
  (( STATUS_LEFT < 1 )) && STATUS_LEFT=1
  PROMPT_ROW=$(( STATUS_ROW + 1 ))
  # the greeting sits just below the logo, on the tagline row
  WELCOME_ROW=$(( TOP_ROW + LOGO_H ))
  WELCOME_LEFT=$(( (COLS - WELCOME_LEN) / 2 + 1 ))
  (( WELCOME_LEFT < 1 )) && WELCOME_LEFT=1
}

add_frame() { # $1 = frame string, $2 = delay in ms (halved when --fast)
  FRAMES+=("$1")
  t_ms "$2"
  DELAYS+=("$T_SEC")
}

build_welcome_timeline() {
  FRAMES=(); DELAYS=()
  local i
  # 0. welcome beat: wipe in, sheen across, rest, clear
  for (( i=0; i<${#WELCOME_FRAMES[@]}; i++ )); do
    add_frame "${WELCOME_FRAMES[i]}" "$T_WELCOME"
  done
}

build_rest_timeline() {
  FRAMES=(); DELAYS=()
  local i step centre

  # 1. logo wipe-in: white leading edge scans left -> right, gradient behind
  #    (the step scales with the logo size so the sweep keeps its pace)
  for (( i=0; i<LOGO_W-1; i+=WIPE_STEP )); do
    compose_wipe_frame "$i"
    add_frame "$OUT" "$T_WIPE"
  done
  add_frame "$LOGO_BASE_FRAME" "$T_WIPE"

  # 2. sheen out, rest, sheen back (faster), ending on the clean base logo
  for (( centre=SHEEN_START; centre<=SHEEN_END; centre+=SHEEN_STEP )); do
    compose_sheen_frame "$centre"
    add_frame "$OUT" "$T_SHEEN"
  done
  for (( i=0; i<SHEEN_REST_TICKS; i++ )); do
    add_frame "$LOGO_BASE_FRAME" "$T_REST"
  done
  for (( centre=SHEEN_END; centre>=SHEEN_CLEAR; centre-=SHEEN_STEP )); do
    compose_sheen_frame "$centre"
    add_frame "$OUT" "$T_SHEEN_RETURN"
  done
  add_frame "$LOGO_BASE_FRAME" "$T_SHEEN_RETURN"

  # 3. tagline types on, 4. spinner + blue progress bar, 5. ready
  for (( i=0; i<${#TAG_FRAMES[@]}; i++ )); do
    add_frame "${TAG_FRAMES[i]}" "$T_TYPE"
  done
  for (( step=0; step<=STATUS_STEPS; step++ )); do
    add_frame "${STATUS_FRAMES[step]}" "$T_BAR"
  done
  add_frame "$STATUS_READY_FRAME" "$T_READY"
}

# Everything except the expensive logo wipe/sheen frames, which are built
# after the welcome beat finishes (so the greeting starts instantly and the
# precompute happens while the greeting has just cleared).
prepare_scene() {
  build_welcome_text
  compute_layout
  build_logo_rows
  compose_logo_base
  build_welcome_frames
  build_welcome_timeline
  build_tag_frames
  build_status_frames
}

# Full scene rebuild, used on resize at the prompt / fallback paths.
build_scene() {
  prepare_scene
  build_rest_timeline
}

# ============================================================================
#  playback + finale
# ============================================================================

play_timeline() {
  local i n
  while :; do
    if (( RESIZED )); then
      RESIZED=0
      term_size
      select_logo
      if ! anim_size_ok; then
        cleanup
        run_static
        exit 0
      fi
      # restart from the welcome beat on the new geometry
      prepare_scene
      PHASE=welcome
      printf '%s' "$CLEAR_SCREEN"
      continue
    fi
    n=${#FRAMES[@]}
    for (( i=0; i<n; i++ )); do
      printf '%s' "${FRAMES[i]}"
      IFS= read -rsn1 -t "${DELAYS[i]}" _ 2>/dev/null || true
      (( RESIZED )) && break
    done
    (( RESIZED )) && continue
    return 0
  done
}

# Discard pending keypresses (so keys mashed during the animation or the tail
# of an escape sequence can't trigger "press any key" by accident).
drain_input() {
  local t=${1:-0.02} n=0
  while (( n < 64 )) && IFS= read -rsn1 -t "$t" _ 2>/dev/null; do
    n=$(( n + 1 ))
  done
  return 0
}

prompt_draw() { # $1 = color escape to draw the prompt in
  printf '\r\e[2K%*s%s%s%s' "$PROMPT_PAD" '' "$1" "$PROMPT_TEXT" "$RESET"
}

prompt_pad() {
  PROMPT_PAD=$(( (COLS - ${#PROMPT_TEXT}) / 2 ))
  (( PROMPT_PAD < 0 )) && PROMPT_PAD=0
}

wait_for_key() {
  local dim=0 rc pulse key=""
  if (( RESIZED )); then RESIZED=0; term_size; fi
  prompt_pad
  t_ms "$PROMPT_PULSE_MS"; pulse=$T_SEC
  drain_input 0.02
  prompt_draw "$P_BRIGHT"
  while :; do
    if IFS= read -rsn1 -t "$pulse" key 2>/dev/null; then
      [[ $key == [qQ] ]] && exit 130
      break
    else
      rc=$?
      if (( rc > 128 )); then
        if (( RESIZED )); then RESIZED=0; term_size; prompt_pad; fi
        if (( dim )); then prompt_draw "$P_BRIGHT"; dim=0
        else prompt_draw "$P_DIM"; dim=1; fi
      else
        break
      fi
    fi
  done
  drain_input 0.03
  printf '\n'
}

finale() {
  if (( RESIZED )); then
    RESIZED=0
    term_size
    select_logo
    if ! anim_size_ok; then
      cleanup
      run_static
      exit 0
    fi
    build_scene
    printf '%s%s%s' "$CLEAR_SCREEN" "$LOGO_BASE_FRAME" "$TAGLINE_BASE_FRAME"
  fi
  # drop the transient status bar, park the cursor on the prompt row
  printf '\e[%d;1H\e[2K\e[%d;1H' "$STATUS_ROW" "$PROMPT_ROW"
  wait_for_key
}

# ============================================================================
#  static mode (non-TTY, NO_COLOR, --static, too-small terminal, bad widths)
# ============================================================================

run_static() {
  local use_color=0
  if (( IS_TTY_STDOUT )) && [[ $COLOR_MODE != none ]] && logo_widths_ok; then use_color=1; fi

  if (( use_color )); then
    local r pad
    term_size
    select_logo
    init_colors
    apply_tty_palette
    build_logo_rows
    pad=$(( (COLS - LOGO_W) / 2 )); (( pad < 0 )) && pad=0
    for (( r=0; r<LOGO_H; r++ )); do
      printf '%*s%s%s\n' "$pad" '' "${LOGO_ROW_STR[r]}" "$RESET"
    done
    printf '\n'
    pad=$(( (COLS - TAG_LEN) / 2 )); (( pad < 0 )) && pad=0
    printf '%*s%s%s\n' "$pad" '' "$TAG_TEXT" "$RESET"
  else
    LOGO_KIND=regular
    set_logo sm
    local line
    for line in "${LOGO_LINES[@]}"; do
      printf '%s\n' "$line"
    done
    printf '\n%s\n' "$TAG_TEXT"
  fi
  return 0
}

# ============================================================================
#  main
# ============================================================================

main() {
  detect_color_mode

  if (( IS_TTY_STDIN && IS_TTY_STDOUT && ! FORCE_STATIC )) && [[ $COLOR_MODE != none ]]; then
    term_size
    select_logo
    if anim_size_ok && logo_widths_ok; then
      ANIMATE=1
    fi
  fi

  if (( ! ANIMATE )); then
    run_static
    exit 0
  fi

  init_colors
  prepare_scene
  # A freshly mapped terminal window can still be settling while we prepare;
  # if the size changed in the meantime, rebuild for the real geometry.
  if (( RESIZED )); then
    RESIZED=0
    term_size
    select_logo
    if ! anim_size_ok; then
      run_static
      exit 0
    fi
    prepare_scene
  fi

  if (( USE_ALT )); then
    printf '%s%s%s' "$ALT_ON" "$CLEAR_SCREEN" "$HIDE_CURSOR"
    ALT_ACTIVE=1
  else
    printf '%s%s' "$CLEAR_SCREEN" "$HIDE_CURSOR"
  fi
  CURSOR_HIDDEN=1
  apply_tty_palette

  PHASE=welcome
  while :; do
    play_timeline
    if [[ $PHASE == welcome ]]; then
      PHASE=rest
      build_rest_timeline
    else
      break
    fi
  done
  finale
  exit 0
}

main "$@"
}

# ============================================================================
#  main
# ============================================================================
main() {
  detect_color
  init_colors
  setup_ui

  # Preflight runs before the screen is cleared, so a sudo prompt or a fatal
  # error still has the normal shell context around it.
  preflight

  if (( TTY )); then clear_screen; fi

  # 1. Update the system and install gum + terminus-font FIRST: the intro,
  #    ter-128b console font and gum UI must not run against a bare Arch base.
  section "01" "System"
  ensure_base_tools

  # 2. Switch the console font to ter-128b now that terminus-font is present.
  #    Changing the console font can change the console rows/columns, so refresh
  #    the geometry before drawing the intro, message screen and dashboard.
  apply_console_font
  if (( TTY )); then setup_ui; fi

  # 3. The embedded intro plays.
  if (( RUN_INTRO )); then
    run_intro_step
  fi
  if (( TTY )); then setup_ui; fi

  # 4. Message screen: Rebel "Solace" logo + the plan box + the Enter gate.
  #    (With --yes on a colored TTY the gate is skipped, so don't flash it.)
  if (( ! ASSUME_YES )) || (( ! TTY )) || [[ $COLOR_MODE == none ]] || (( ${#PREFLIGHT_WARNINGS[@]} > 0 )); then
    if (( TTY )); then clear_screen; fi
    draw_logo
    local note
    for note in "${PREFLIGHT_WARNINGS[@]}"; do
      warn "$note"
    done
    if (( ${#PREFLIGHT_WARNINGS[@]} > 0 )); then say ""; fi
    if [[ -n $FONT_NOTE ]]; then
      say "  ${C_DIM}${FONT_NOTE}${R}"
      say ""
    fi
    show_plan
    wait_for_enter
  fi

  # 5. Install dashboard: header + live progress bar above the sections.
  progress_init
  TASKS_DONE=1
  PROGRESS_LABEL="System updated"
  if (( TTY )) && [[ $COLOR_MODE != none ]]; then
    clear_screen
    if (( TERM_ROWS >= 22 && TERM_COLS >= 60 )); then
      PIN_HEADER=1
    fi
    draw_logo
    if (( PIN_HEADER )); then
      setup_pinned_progress
    else
      progress_redraw
    fi
  else
    progress_redraw
  fi

  choose_extras
  install_packages
  deploy
  services
  finish
  log "install finished successfully"
}

main "$@"

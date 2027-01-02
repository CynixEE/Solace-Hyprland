#!/usr/bin/env bash
# ============================================================================
#  uninstall.sh — Solace Hyprland: safe, pretty uninstaller
#
#  Removes the Solace rice installed by install.sh:
#    - backs up your current Solace config targets before touching them
#    - removes the Solace ~/.config entries (optionally restoring the
#      pre-install backup that install.sh saved)
#    - removes only the wallpaper files that are identical copies from the repo
#    - restores or removes the SDDM Sugar Candy theme + config, disables SDDM
#    - optionally purges Solace-specific packages (opt-in via prompt or --purge)
#
#  Run it from the root of the Solace-Hyprland repo as your normal user:
#
#      ./uninstall.sh [options]
#
#  Options:
#      --yes, -y         skip the questions (safe defaults: remove configs,
#                        wallpapers, SDDM and restore a pre-install backup;
#                        packages are kept unless --purge is also given)
#      --purge           also remove Solace-specific packages with pacman -Rns
#      --dry-run, -n     print the plan and commands; change nothing
#      --keep-sddm       leave the SDDM Sugar Candy theme and config alone
#      --keep-wallpapers leave ~/Pictures/wallpapers untouched
#      --no-restore      do not restore the pre-install config backup
#      --no-color        plain output, no colors
#      -h, --help        show help
#
#  Environment:
#      NO_COLOR=1        same as --no-color
#
#  Exit codes: 0 success, 1 failure, 2 bad usage, 130 cancelled.
# ============================================================================

set -Eeuo pipefail
export LC_ALL=C.UTF-8

# ---------------------------------------------------------------------------
# options
# ---------------------------------------------------------------------------
ASSUME_YES=0
DO_PURGE=0
DRY_RUN=0
KEEP_SDDM=0
KEEP_WALLPAPERS=0
NO_RESTORE=0
NO_COLOR_OPT=0

usage() {
  cat <<'EOF'
Usage: ./uninstall.sh [options]

Removes the Solace Hyprland rice and restores what it can from its backups.
Run it from the root of the Solace-Hyprland repo as your normal user.

  --yes, -y         skip the questions (removes configs, wallpapers, SDDM and
                    restores a pre-install backup; keeps packages unless --purge)
  --purge           also remove Solace-specific packages with pacman -Rns
  --dry-run, -n     print what would be done; change nothing
  --keep-sddm       leave the SDDM Sugar Candy theme and config untouched
  --keep-wallpapers leave ~/Pictures/wallpapers untouched
  --no-restore      do not restore the pre-install config backup
  --no-color        plain output, no colors
  -h, --help        show this help

Environment:
  NO_COLOR=1        same as --no-color

Exit codes: 0 success, 1 failure, 2 bad usage, 130 cancelled.
EOF
}

while (( $# )); do
  case "$1" in
    --yes|-y)         ASSUME_YES=1 ;;
    --purge)          DO_PURGE=1 ;;
    --dry-run|-n)     DRY_RUN=1 ;;
    --keep-sddm)      KEEP_SDDM=1 ;;
    --keep-wallpapers) KEEP_WALLPAPERS=1 ;;
    --no-restore)     NO_RESTORE=1 ;;
    --no-color)       NO_COLOR_OPT=1 ;;
    -h|--help)        usage; exit 0 ;;
    *) printf 'uninstall.sh: unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

# ---------------------------------------------------------------------------
# constants + state
# ---------------------------------------------------------------------------
REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
STATE_DIR="$HOME/.local/state/solace"
BACKUP_DIR="$STATE_DIR/backups"
STAMP=$(date +%Y%m%d-%H%M%S)
LOG_FILE=/dev/null
SUDO_KEEPALIVE_PID=0
HAVE_GUM=0
USE_GUM=0
TTY=0
IS_CONSOLE=0
CANCELLED_MSG=0
DIED=0

REMOVE_CONFIGS=1
REMOVE_WALLPAPERS=1
REMOVE_SDDM=0
SDDM_INSTALLED=0
SDDM_FOUND=0
RESTORE_BACKUP=0
PURGE_PACKAGES=0
PREINSTALL_BACKUP=""
RESTORE_ARCHIVE=""
UNINSTALL_BACKUP=""

TASKS_TOTAL=5
TASKS_DONE=0
PROGRESS_LABEL="Starting"
PROGRESS_LINE=""
BAR_WIDTH=28

if [[ -t 0 && -t 1 ]]; then TTY=1; fi
if (( TTY )); then
  if [[ ${TERM:-} == linux ]]; then IS_CONSOLE=1; fi
  if (( ! IS_CONSOLE )); then
    _solace_tty=$(tty 2>/dev/null || true)
    case $_solace_tty in
      /dev/tty[0-9]*|/dev/console) IS_CONSOLE=1 ;;
    esac
    unset _solace_tty
  fi
fi

# ---------------------------------------------------------------------------
# look & feel (same Solace palette/logo as install.sh)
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
PLAN_W=70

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
      ;;
    *)
      C_LIGHT=""; C_MID=""; C_DARK=""; C_OK=""; C_ERR=""; C_ACC=""; C_CHIP=""
      C_LOGO_TOP=""; C_LOGO_BOT=""; C_SHADOW=""
      GUM_ACCENT=""
      ;;
  esac
  if [[ $COLOR_MODE != none ]]; then
    C_BOLD="${e}[1m"
    C_DIM="${e}[90m"
    R="${e}[0m"
  fi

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
# plan box + Enter gate
# ---------------------------------------------------------------------------
PLAN_LINES=()

plan_top() {
  local title="Uninstall plan"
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
  say ""
  if (( TERM_COLS >= PLAN_W + 6 )) && [[ $COLOR_MODE != none ]]; then
    plan_top
    for line in "${PLAN_LINES[@]}"; do plan_row "$line"; done
    plan_bottom
  else
    for line in "${PLAN_LINES[@]}"; do
      say "  $BULLET $line"
    done
  fi
  say ""
  if (( DRY_RUN )); then
    printf '  %s%s%s %sDry run:%s no files, packages or services will be changed.\n\n' \
      "$C_ACC" "$DRY_MARK" "$R" "$C_BOLD" "$R"
  fi
}

wait_for_enter() {
  if (( ! TTY || ASSUME_YES || DRY_RUN )); then
    return 0
  fi
  local text="Press Enter to start the uninstall"
  local hint="Ctrl+C to cancel"
  local bright="${C_BOLD}${text}${R}  ${C_DIM}${BOX_DOT}  ${C_ACC}${hint}${R}"
  local dimmed="${C_DIM}${text}  ${BOX_DOT}  ${hint}${R}"
  local dim=0 rc=0 key=""

  if [[ $COLOR_MODE == none ]]; then
    printf '  %s Press Enter to start the uninstall (Ctrl+C to cancel): ' "$BULLET"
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
# progress bar
# ---------------------------------------------------------------------------
progress_init() {
  local w=$(( TERM_COLS - 50 ))
  if (( w < 12 )); then w=12; fi
  if (( w > 36 )); then w=36; fi
  BAR_WIDTH=$w
}

progress_render() {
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
  printf '%s\n' "$PROGRESS_LINE"
}

progress_advance() {
  local label=$1
  TASKS_DONE=$(( TASKS_DONE + 1 ))
  if (( TASKS_DONE >= TASKS_TOTAL )); then
    TASKS_DONE=$TASKS_TOTAL
    label="Done"
  fi
  PROGRESS_LABEL=$label
  progress_redraw
}

# ---------------------------------------------------------------------------
# logged command execution
# ---------------------------------------------------------------------------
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
  if (( TTY )) && [[ $COLOR_MODE != none ]]; then
    printf '\r\e[2K  %s%s%s %s' "$C_DIM" "$ARROW" "$R" "$title"
    if "$@" >>"$LOG_FILE" 2>&1; then
      printf '\r\e[2K'
      ok "$title"
      return 0
    fi
    printf '\r\e[2K'
  else
    printf '  %s%s%s %s\n' "$C_DIM" "$ARROW" "$R" "$title"
    if "$@" >>"$LOG_FILE" 2>&1; then
      ok "$title"
      return 0
    fi
  fi
  printf '  %s%s%s %s\n' "$C_ACC" "$FAIL_MARK" "$R" "$title" >&2
  return 1
}

# ---------------------------------------------------------------------------
# prompts
# ---------------------------------------------------------------------------
ask_yes_no() { # $1 = question, $2 = default y|n
  local prompt=$1 default=${2:-n} ans=""
  if (( USE_GUM )); then
    if [[ $default == y ]]; then
      gum confirm --default=true --affirmative "Yes" --negative "No" "$prompt"
    else
      gum confirm --default=false --affirmative "Yes" --negative "No" "$prompt"
    fi
    return $?
  fi
  if [[ $default == y ]]; then
    printf '  %s%s%s %s %s[Y/n]%s ' "$C_ACC" "$BULLET" "$R" "$prompt" "$C_DIM" "$R"
    read -r ans || true
    case "$ans" in n*|N*) return 1 ;; *) return 0 ;; esac
  else
    printf '  %s%s%s %s %s[y/N]%s ' "$C_ACC" "$BULLET" "$R" "$prompt" "$C_DIM" "$R"
    read -r ans || true
    case "$ans" in y*|Y*) return 0 ;; *) return 1 ;; esac
  fi
}

# ---------------------------------------------------------------------------
# detection helpers
# ---------------------------------------------------------------------------
sddm_present() {
  [[ -d /usr/share/sddm/themes/sugar-candy ]] && return 0
  [[ -f /etc/sddm.conf.d/theme.conf ]] && return 0
  grep -qs '^Current=sugar-candy' /etc/sddm.conf 2>/dev/null && return 0
  return 1
}

latest_backup() { # $1 = filename prefix, e.g. sddm.conf or theme.conf
  local prefix=$1 f latest=""
  shopt -s nullglob
  for f in "$BACKUP_DIR/$prefix"-*; do
    [[ -f $f ]] && latest=$f
  done
  shopt -u nullglob
  printf '%s' "$latest"
}

find_preinstall_backup() {
  local f latest=""
  shopt -s nullglob
  for f in "$BACKUP_DIR"/solace-backup-*.tar.gz; do
    [[ -f $f ]] && latest=$f
  done
  shopt -u nullglob
  printf '%s' "$latest"
}

other_dm_present() {
  local dm
  for dm in gdm.service lightdm.service ly.service greetd.service; do
    if systemctl list-unit-files --no-legend "$dm" 2>/dev/null | grep -q "^$dm"; then
      return 0
    fi
  done
  return 1
}

# ---------------------------------------------------------------------------
# operations
# ---------------------------------------------------------------------------
backup_current_configs() {
  local -a rels=()
  local src base
  shopt -s nullglob
  for src in "$REPO_DIR"/.config/*; do
    base=${src##*/}
    if [[ -e $HOME/.config/$base || -L $HOME/.config/$base ]]; then
      rels+=(".config/$base")
    fi
  done
  shopt -u nullglob
  if (( ${#rels[@]} == 0 )); then
    log "no current config targets to back up"
    return 0
  fi
  mkdir -p "$BACKUP_DIR" || return 1
  local archive="$BACKUP_DIR/uninstall-backup-$STAMP.tar.gz"
  tar -czf "$archive" -C "$HOME" "${rels[@]}" || return 1
  UNINSTALL_BACKUP=$archive
  log "backed up ${#rels[@]} config target(s) to $archive"
}

remove_config_targets() {
  local src base
  shopt -s nullglob
  for src in "$REPO_DIR"/.config/*; do
    base=${src##*/}
    if [[ -e $HOME/.config/$base || -L $HOME/.config/$base ]]; then
      rm -rf -- "$HOME/.config/$base" || return 1
      log "removed $HOME/.config/$base"
    fi
  done
  shopt -u nullglob
  return 0
}

restore_preinstall_backup() {
  local archive=$RESTORE_ARCHIVE
  [[ -n $archive && -f $archive ]] || return 1
  tar -xzf "$archive" -C "$HOME"
  log "restored pre-install backup $archive into $HOME"
}

remove_wallpaper_copies() {
  local src name dest removed=0
  shopt -s nullglob
  for src in "$REPO_DIR"/wallpapers/*; do
    [[ -f $src ]] || continue
    name=${src##*/}
    dest="$HOME/Pictures/wallpapers/$name"
    if [[ -f $dest ]] && cmp -s -- "$src" "$dest"; then
      rm -f -- "$dest"
      removed=$(( removed + 1 ))
      log "removed wallpaper copy $dest"
    fi
  done
  shopt -u nullglob
  rmdir "$HOME/Pictures/wallpapers" 2>/dev/null || true
  log "removed $removed identical wallpaper copy/copies"
  return 0
}

remove_sddm_theme_and_config() {
  local bk=""
  # Remove the deployed Sugar Candy theme.
  sudo rm -rf -- /usr/share/sddm/themes/sugar-candy || return 1
  # Restore pre-install SDDM configs when install.sh saved them; otherwise
  # remove the config files the installer deployed.
  bk=$(latest_backup sddm.conf)
  if [[ -n $bk ]]; then
    sudo cp -a -- "$bk" /etc/sddm.conf || return 1
  else
    sudo rm -f -- /etc/sddm.conf || return 1
  fi
  bk=$(latest_backup theme.conf)
  if [[ -n $bk ]]; then
    sudo install -d /etc/sddm.conf.d || return 1
    sudo cp -a -- "$bk" /etc/sddm.conf.d/theme.conf || return 1
  else
    sudo rm -f -- /etc/sddm.conf.d/theme.conf || return 1
  fi
  return 0
}

disable_sddm_service() {
  if systemctl list-unit-files --no-legend sddm.service 2>/dev/null | grep -q '^sddm.service'; then
    sudo systemctl disable sddm.service || return 1
  fi
  if [[ $(systemctl get-default 2>/dev/null || true) == graphical.target ]] && ! other_dm_present; then
    sudo systemctl set-default multi-user.target || return 1
  fi
  return 0
}

purge_solace_packages() {
  local -a want=()
  local -a installed=()
  local p
  want+=(
    hyprland xdg-desktop-portal-hyprland hyprpaper hypridle hyprlock hyprpolkitagent
    waybar mako rofi kitty fish starship fastfetch neovim btop
    thunar thunar-volman tumbler ffmpegthumbnailer poppler-glib
    adw-gtk-theme pavucontrol qt5ct qt6ct cliphist wl-clipboard
    grim slurp matugen imagemagick
    noto-fonts-emoji noto-fonts-cjk ttf-liberation ttf-dejavu
    ttf-jetbrains-mono-nerd papirus-icon-theme capitaine-cursors
    terminus-font gum brave-bin brave-debloater
  )
  if (( REMOVE_SDDM )); then
    want+=(sddm qt5-declarative qt5-graphicaleffects qt5-quickcontrols2 qt5-svg)
  fi
  for p in "${want[@]}"; do
    if pacman -Q "$p" >/dev/null 2>&1; then
      installed+=("$p")
    fi
  done
  if (( ${#installed[@]} == 0 )); then
    log "no Solace packages are installed"
    return 0
  fi
  log "purging packages: ${installed[*]}"
  sudo pacman -Rns --noconfirm "${installed[@]}"
}

# ---------------------------------------------------------------------------
# preflight
# ---------------------------------------------------------------------------
preflight() {
  if (( EUID == 0 )); then
    die "Run uninstall.sh as your normal user, not root (sudo is used when needed)."
  fi
  if [[ ! -d $REPO_DIR/.config ]]; then
    die "Solace payload missing: $REPO_DIR/.config not found. Run uninstall.sh from the repo root."
  fi
  if ! command -v sudo >/dev/null 2>&1; then
    warn "sudo not found; system-wide steps (SDDM, packages) may fail."
  fi
  if ! command -v pacman >/dev/null 2>&1; then
    warn "pacman not found; package purge will not work."
  fi

  HAVE_GUM=0
  if command -v gum >/dev/null 2>&1; then HAVE_GUM=1; fi
  if (( HAVE_GUM && TTY )) && [[ $COLOR_MODE != none ]]; then
    USE_GUM=1
  fi

  if (( ! DRY_RUN )); then
    if command -v sudo >/dev/null 2>&1; then
      sudo -v || die "sudo authentication failed."
      (
        while true; do
          sudo -n true 2>/dev/null || true
          sleep 50
          kill -0 "$$" 2>/dev/null || exit 0
        done
      ) >/dev/null 2>&1 &
      SUDO_KEEPALIVE_PID=$!
    fi
    mkdir -p "$STATE_DIR"
    LOG_FILE="$STATE_DIR/uninstall.log"
    : >>"$LOG_FILE"
    printf '\n===== Solace uninstall %s =====\n' "$(date '+%Y-%m-%d %H:%M:%S')" >>"$LOG_FILE" || true
    log "repo: $REPO_DIR  user: $(id -un)  args: yes=$ASSUME_YES purge=$DO_PURGE dry=$DRY_RUN keep_sddm=$KEEP_SDDM keep_wallpapers=$KEEP_WALLPAPERS no_restore=$NO_RESTORE"
  fi
}

# ---------------------------------------------------------------------------
# options selection
# ---------------------------------------------------------------------------
choose_options() {
  REMOVE_CONFIGS=1
  REMOVE_WALLPAPERS=1
  REMOVE_SDDM=0
  RESTORE_BACKUP=0
  PURGE_PACKAGES=0

  PREINSTALL_BACKUP=$(find_preinstall_backup)
  if sddm_present; then SDDM_INSTALLED=1; else SDDM_INSTALLED=0; fi
  SDDM_FOUND=$SDDM_INSTALLED
  if (( KEEP_WALLPAPERS )); then REMOVE_WALLPAPERS=0; fi
  if (( KEEP_SDDM )); then SDDM_FOUND=0; fi

  if (( ASSUME_YES || DRY_RUN || ! TTY )); then
    REMOVE_SDDM=$SDDM_FOUND
    if (( ! NO_RESTORE )) && [[ -n $PREINSTALL_BACKUP ]]; then RESTORE_BACKUP=1; fi
    if (( DO_PURGE )); then PURGE_PACKAGES=1; fi
  else
    say ""
    if ! ask_yes_no "Remove Solace configs from ~/.config? (a safety backup is saved first)" y; then
      REMOVE_CONFIGS=0
    fi
    if (( ! KEEP_WALLPAPERS )); then
      if ! ask_yes_no "Remove identical Solace wallpaper copies from ~/Pictures/wallpapers?" y; then
        REMOVE_WALLPAPERS=0
      fi
    fi
    if (( SDDM_FOUND )); then
      if ask_yes_no "Remove the SDDM Sugar Candy theme and its config? (restores backups if any)" y; then
        REMOVE_SDDM=1
      else
        REMOVE_SDDM=0
      fi
    fi
    if (( REMOVE_CONFIGS && ! NO_RESTORE )) && [[ -n $PREINSTALL_BACKUP ]]; then
      if ask_yes_no "Restore the pre-install config backup from $(basename "$PREINSTALL_BACKUP")?" y; then
        RESTORE_BACKUP=1
      else
        RESTORE_BACKUP=0
      fi
    fi
    if (( DO_PURGE )); then
      PURGE_PACKAGES=1
    else
      if ask_yes_no "Also purge Solace packages with pacman -Rns? (optional, may remove shared apps)" n; then
        PURGE_PACKAGES=1
      else
        PURGE_PACKAGES=0
      fi
    fi
  fi

  if (( RESTORE_BACKUP )); then RESTORE_ARCHIVE=$PREINSTALL_BACKUP; fi
  if (( ! REMOVE_CONFIGS )); then RESTORE_BACKUP=0; RESTORE_ARCHIVE=""; fi
}

build_plan() {
  PLAN_LINES=()
  if (( REMOVE_CONFIGS )); then
    PLAN_LINES+=("Back up current configs, then remove Solace ~/.config entries")
    if (( RESTORE_BACKUP )); then
      PLAN_LINES+=("Restore pre-install backup: $(basename "$RESTORE_ARCHIVE")")
    else
      PLAN_LINES+=("Remove configs without restoring a pre-install backup")
    fi
  else
    PLAN_LINES+=("Keep all ~/.config entries untouched")
  fi
  if (( REMOVE_WALLPAPERS )); then
    PLAN_LINES+=("Remove identical Solace wallpaper copies from ~/Pictures/wallpapers")
  else
    PLAN_LINES+=("Keep ~/Pictures/wallpapers untouched")
  fi
  if (( REMOVE_SDDM )); then
    PLAN_LINES+=("Remove Sugar Candy SDDM theme/config and disable SDDM")
  elif (( SDDM_INSTALLED )); then
    PLAN_LINES+=("Keep the SDDM Sugar Candy theme and config")
  else
    PLAN_LINES+=("SDDM Sugar Candy theme not installed")
  fi
  if (( PURGE_PACKAGES )); then
    PLAN_LINES+=("Purge Solace-specific packages with pacman -Rns")
  else
    PLAN_LINES+=("Keep installed packages (re-run with --purge to remove them)")
  fi
}

# ---------------------------------------------------------------------------
# main
# ---------------------------------------------------------------------------
main() {
  detect_color
  init_colors
  setup_ui
  preflight

  if (( TTY )); then clear_screen; fi
  draw_logo

  section "01" "Uninstall options"
  say "  ${C_DIM}This removes the Solace rice and restores what install.sh backed up.${R}"
  choose_options
  build_plan
  show_plan
  wait_for_enter

  if (( ! REMOVE_CONFIGS && ! REMOVE_WALLPAPERS && ! REMOVE_SDDM && ! PURGE_PACKAGES )); then
    section "" "Finished"
    ok "Nothing selected; nothing was changed."
    return 0
  fi

  progress_init
  progress_redraw

  # --- configs -------------------------------------------------------------
  section "02" "Solace configs"
  if (( REMOVE_CONFIGS )); then
    if run_step "Backing up current Solace config targets" backup_current_configs; then
      progress_advance "Current configs backed up"
    else
      warn "Could not back up current configs; leaving ~/.config untouched."
      REMOVE_CONFIGS=0
      progress_advance "Config backup failed"
    fi
  else
    say "  ${C_DIM}Kept ~/.config untouched.${R}"
    progress_advance "Configs kept"
  fi

  if (( REMOVE_CONFIGS )); then
    if run_step "Removing Solace config targets from ~/.config" remove_config_targets; then
      progress_advance "Configs removed"
    else
      warn "Could not remove all Solace config targets; see $LOG_FILE."
      progress_advance "Config removal incomplete"
    fi
    if (( RESTORE_BACKUP )) && [[ -n $RESTORE_ARCHIVE ]]; then
      if run_step "Restoring pre-install config backup" restore_preinstall_backup; then
        :
      else
        warn "Could not restore $RESTORE_ARCHIVE; the safety backup is in $UNINSTALL_BACKUP."
      fi
    fi
  else
    progress_advance "Configs kept"
  fi

  # --- wallpapers ----------------------------------------------------------
  section "03" "Wallpapers"
  if (( REMOVE_WALLPAPERS )); then
    if run_step "Removing identical Solace wallpaper copies" remove_wallpaper_copies; then
      progress_advance "Wallpapers cleaned"
    else
      warn "Could not clean ~/Pictures/wallpapers."
      progress_advance "Wallpaper cleanup failed"
    fi
  else
    say "  ${C_DIM}Kept ~/Pictures/wallpapers untouched.${R}"
    progress_advance "Wallpapers kept"
  fi

  # --- SDDM ----------------------------------------------------------------
  section "04" "SDDM"
  if (( REMOVE_SDDM )); then
    if run_step "Removing Sugar Candy theme and SDDM config" remove_sddm_theme_and_config; then
      :
    else
      warn "Could not fully remove the SDDM theme/config; see $LOG_FILE."
    fi
    if run_step "Disabling SDDM and restoring the boot target" disable_sddm_service; then
      :
    else
      warn "Could not disable SDDM or reset the boot target; see $LOG_FILE."
    fi
    progress_advance "SDDM cleaned"
  elif (( SDDM_INSTALLED )); then
    say "  ${C_DIM}Kept the SDDM Sugar Candy theme and config.${R}"
    progress_advance "SDDM kept"
  else
    say "  ${C_DIM}SDDM Sugar Candy theme is not installed.${R}"
    progress_advance "SDDM not installed"
  fi

  # --- packages ------------------------------------------------------------
  section "05" "Packages"
  if (( PURGE_PACKAGES )); then
    if (( DRY_RUN )); then
      run_step "Purging Solace packages (only installed ones are removed)" \
        bash -c 'echo "pacman -Rns --noconfirm <installed Solace packages>"'
      progress_advance "Packages would be purged"
    else
      if run_step "Purging Solace-specific packages" purge_solace_packages; then
        progress_advance "Packages purged"
      else
        warn "Package purge did not complete cleanly; see $LOG_FILE."
        progress_advance "Package purge incomplete"
      fi
    fi
  else
    say "  ${C_DIM}Kept installed packages. Re-run with --purge if you want them removed.${R}"
    progress_advance "Packages kept"
  fi

  # --- summary -------------------------------------------------------------
  section "" "Finished"
  if (( DRY_RUN )); then
    printf '  %s%s%s %sDry run complete.%s Nothing on the system was changed.\n' \
      "$C_OK" "$OK_MARK" "$R" "$C_BOLD" "$R"
  else
    printf '  %s%s%s %sSolace is uninstalled.%s\n' \
      "$C_OK" "$OK_MARK" "$R" "$C_BOLD" "$R"
  fi
  say ""
  if (( REMOVE_CONFIGS )); then
    kv_row "Configs" "Removed Solace entries from ~/.config"
    if (( RESTORE_BACKUP )); then
      kv_row "Restored" "$(basename "$RESTORE_ARCHIVE")"
    fi
  else
    kv_row "Configs" "Kept ~/.config untouched"
  fi
  if [[ -n $UNINSTALL_BACKUP ]]; then
    kv_row "Safety" "$UNINSTALL_BACKUP"
  elif (( DRY_RUN && REMOVE_CONFIGS )); then
    kv_row "Safety" "would be saved under $BACKUP_DIR"
  fi
  if (( REMOVE_WALLPAPERS )); then
    kv_row "Wallpapers" "Removed identical Solace copies"
  else
    kv_row "Wallpapers" "Kept ~/Pictures/wallpapers"
  fi
  if (( REMOVE_SDDM )); then
    kv_row "SDDM" "Sugar Candy theme/config removed; SDDM disabled"
  elif (( SDDM_INSTALLED )); then
    kv_row "SDDM" "Sugar Candy theme/config kept"
  else
    kv_row "SDDM" "Not installed"
  fi
  if (( PURGE_PACKAGES )); then
    kv_row "Packages" "Solace-specific packages purged (AUR helper kept)"
  else
    kv_row "Packages" "Left installed"
  fi
  if (( ! DRY_RUN )); then
    kv_row "Log" "$LOG_FILE"
  fi
  say ""
  say "  ${C_LIGHT}${C_BOLD}Notes${R}"
  say "    ${C_ACC}${BULLET}${R} Backups live in ${C_BOLD}$BACKUP_DIR${R}; nothing there was deleted."
  say "    ${C_ACC}${BULLET}${R} Your X11 keyboard layout and personal files were left unchanged."
  say "    ${C_ACC}${BULLET}${R} Reboot to leave any running Hyprland session."
  say ""
  if (( DRY_RUN || ASSUME_YES || ! TTY )); then
    return 0
  fi
  local ans=""
  if (( USE_GUM )); then
    if gum confirm --default=false --affirmative "Yes, Reboot" --negative "No, I'll reboot later" \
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

kv_row() { # $1 = label, $2 = value
  printf '  %s%-10s%s %s\n' "$C_MID" "$1" "$R" "$2"
}

cleanup() {
  local rc=$?
  if (( SUDO_KEEPALIVE_PID > 0 )); then
    kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
  fi
  return "$rc"
}

on_int() {
  DIED=1
  if (( ! CANCELLED_MSG )); then
    CANCELLED_MSG=1
    printf '\n  %s%s%s\n' "$C_MID" "Uninstall cancelled." "$R"
  fi
  exit 130
}

trap cleanup EXIT
trap on_int INT
trap 'exit 143' TERM

main "$@"

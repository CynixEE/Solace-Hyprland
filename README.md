# CYNIX install intro

A pure-bash animated greeting for the top of `./install.sh`, shown before the
theme picker. It plays a short Omarchy-style intro and then waits on
`press any key to exit`:

1. `welcome to the installer, <you>` wipes in just below the logo, near the
   top of the screen, in the terminal's normal text color with a white sheen
   sweep (~1 s; the name comes from `$USER`, falling back to `id -un`, or
   drops to `welcome to the installer` when it is missing, has odd
   characters, or is longer than 16 characters).
2. The SOLACE wordmark wipes in left to right in three shades of periwinkle
   blue — dark on the outside, lighter toward the centre — then a bold white
   sheen sweeps diagonally across it and returns.
3. `arch linux · hyprland · catppuccin` types on in normal text color with a
   light-blue block cursor.
4. A light-blue spinner and progress bar (light filled cells, dark empty
   cells) run `warming up the rice … 100%` and flip to a light-blue check
   mark and a normal-colored `ready`.
5. The status line clears, `press any key to exit` pulses softly (normal vs.
   dim gray) below the tagline, and any key closes the alternate screen so
   your install script continues on the normal screen.

```text
.▄▄ ·       ▄▄▌   ▄▄▄·  ▄▄· ▄▄▄ .
▐█ ▀. ▪     ██•  ▐█ ▀█ ▐█ ▌▪▀▄.▀·
▄▀▀▀█▄ ▄█▀▄ ██▪  ▄█▀▀█ ██ ▄▄▐▀▀▪▄
▐█▄▪▐█▐█▌.▐▌▐█▌▐▌▐█ ▪▐▌▐███▌▐█▄▄▌
 ▀▀▀▀  ▀█▄▀▪.▀▀▀  ▀  ▀ ·▀▀▀  ▀▀▀ 

arch linux · hyprland · catppuccin

press any key to exit
```

*(The sample shows the exact 33×5 reference wordmark used for plain output
and small terminals. Larger terminals get a 2× (66×10) or 3× (99×15)
pixel-scaled version of the same art, centered horizontally near the top with
two blank rows above it. Only the decorative pieces — logo, cursor, spinner,
progress bar, and check mark — are colored; all text stays in your terminal's
normal foreground color. The prompt appears at the end of the animated intro;
static fallbacks print just the logo and tagline. It reaches the prompt in
about 4.5 s, or about 2.4 s with `--fast`.)*

## Hook into `install.sh`

Add one line near the top of your `install.sh`:

```bash
"$(dirname "$0")/intro.sh" || exit $?
```

It returns `0` after a key is pressed, so the theme picker runs right after on
the normal screen. `Ctrl+C` exits `130`, `SIGTERM` exits `143`, `SIGHUP` exits
`129`, and a bad option exits `2`; the hook propagates them all.

## Requirements

- `bash` 5 and coreutils (`stty`, `wc`, `id`, `cat`).
- No `fastfetch`, Python, `tput`, `figlet`, or other tools at runtime — the
  logo art is embedded directly in the script.
- Works on the bare Linux console with the `ter-128b` font (and VGA 8×16 /
  CP437 fonts): regular terminals get the exact half-block reference art, while
  `TERM=linux` colored runs swap in a console-safe rendering built only from
  glyphs present in `ter-128b` (`█`, `■`, `•`, and spaces). 16-color console
  mode also uses an ASCII spinner and `■` instead of Braille/`✓`.

## Options

| Option | Effect |
| --- | --- |
| `--fast` | Halve all animation delays (tests, impatient runs). |
| `--static` | Skip the animation; print the static banner and exit. |
| `--no-alt-screen` | Draw on the main screen instead of the alternate screen. |
| `--no-color` | Disable color (plain static output). |
| `-h`, `--help` | Show help. |

Environment:

- `NO_COLOR=1` — plain static banner, no escapes.

## Never breaks the install

When the intro can't animate it prints the static logo + tagline banner and
exits `0` immediately, without waiting for a key:

- stdin or stdout is not a TTY (pipes, CI, `install.sh | tee log`), or `TERM=dumb`
- `NO_COLOR` / `--no-color` / `--static` is set
- terminal too small for the active logo: the smallest layout needs 37×10
  cells (33×5 logo + 4 columns of side margin + tagline/status/prompt rows),
  medium needs 70×15, and the large layout needs 103×20
- a logo whose display width doesn't match its character count

When stdout isn't a TTY or color is disabled the banner is plain,
escape-free, and always uses the exact 33×5 reference logo. On a color TTY (for
example a terminal that is just too small) the static banner is still centered
horizontally, colored with the same gradient, and uses whichever logo fits
the window (the console-safe art on `TERM=linux`), so the fallback looks tidy
in scrollback.

Other conveniences:

- Keys mashed during the animation are discarded, not queued; the exit prompt
  still waits for a fresh key press. Arrow-key escape tails are drained so
  nothing leaks into the next `read` in `install.sh`.
- The alternate screen, cursor, palette, and SGR state are restored on exit,
  `Ctrl+C`, `SIGTERM`, and `SIGHUP`.
- Resizing the terminal mid-animation reflows and restarts the animation with
  the logo that fits the new geometry; shrinking below the minimum falls back
  to the static banner. (A freshly mapped terminal window that settles while
  frames are being precomputed is handled the same way.) Resizing while
  waiting at the prompt recenters the prompt.

## Logo sizes

The wordmark is the 33×5 half-block reference art (`. ▄ ▀ ▌ ▐ █ · ▪ •` and
spaces), embedded in three sizes:

| Heredoc | Size | Selected when | Used on |
| --- | --- | --- | --- |
| `LOGO_XL` | 99×15 (3× scale) | cols ≥ 103 and rows ≥ 20 | large terminals |
| `LOGO_MD` | 66×10 (2× scale) | cols ≥ 70 and rows ≥ 15 | typical 80×24 terminals |
| `LOGO_SM` | 33×5 (exact reference) | anything smaller | compact terminals, static/plain fallback |

Selection depends only on geometry — not on `TERM` — so every terminal gets
the larger art when it fits. On the bare Linux console (`TERM=linux` with
color), `ter-128b` lacks half blocks and `▪`, so `CLOGO_XL` (99×15) and
`CLOGO_MD` (66×10) render the same wordmark from `█`, `■`, `•`, and spaces;
the console uses `CLOGO_XL` when XL fits and `CLOGO_MD` otherwise (there is no
console-safe 1× art). Plain/non-TTY fallback output always uses the exact
`LOGO_SM` art.

## Customizing

Everything is in `intro.sh`:

- Logo art: `LOGO_XL`, `LOGO_MD`, `LOGO_SM` heredocs (regular terminals) and
  `CLOGO_XL`, `CLOGO_MD` (console-safe fallback). `set_logo` swaps
  `LOGO_LINES`/width/height/wipe step, and `select_logo` picks XL, MD, or SM
  from `COLS`/`ROWS` (thresholds `LOGO_MARGIN_COLS`, `TOP_MARGIN` and the
  geometry checks near the top). If you edit the art, keep every line the
  same display width, otherwise the script falls back to static output.
- Greeting: `WELCOME_BASE`, `WELCOME_MAX_USER`, `T_WELCOME`,
  `WELCOME_HOLD_TICKS`. It always sits on the row just below the logo.
- Palette: one hue (periwinkle blue), three shades used for the gradient:

  | Shade | Hex | RGB | xterm 256 | 16-color SGR | VGA slot |
  | --- | --- | --- | --- | --- | --- |
  | dark | `#5f87af` | 95, 135, 175 | 67 | `34` | 4 |
  | mid | `#87afd7` | 135, 175, 215 | 110 | `36` | 6 |
  | light | `#afd7ff` | 175, 215, 255 | 153 | `94` | 12 |

  Every non-space logo glyph counts as ink for the gradient, wipe, and sheen.
  The logo runs dark → mid → light in the centre → mid → dark across its
  columns. The typing cursor, spinner, filled progress cells, and check mark
  use the light shade; empty progress cells (`░`) use the dark shade. The
  welcome line, tagline, status message, percentage, `ready`, and prompt all
  stay in the terminal's default foreground; the prompt pulse toggles between
  default and dim gray (`SGR 90`), never blue. There is no dithering.

  Truecolor sends the RGB values, 256-color uses the exact xterm entries
  67/110/153, and 16-color uses `34`/`36`/`94`. On a 16-color Linux console
  (`TERM=linux`) the stock VGA palette entries are not this ramp, so VGA slots
  4, 6, and 12 are temporarily repointed at dark/mid/light via the kernel's
  OSC `P` palette escape, and the stock VGA colors (`#0000aa`, `#00aaaa`,
  `#5555ff`) are put back on exit, signals, and static fallback.

  16-color mode also uses an ASCII `|/-\` spinner and `■` (U+25A0) instead
  of `✓`, because console fonts lack Braille and U+2713. The tagline dot `·`
  and console-art bullet `•` are in `ter-128b` and VGA 8×16. 256-color and
  truecolor modes keep the Braille spinner and `✓`.
- Timing, tagline, status message, bar width, and sheen geometry: the tunables
  block near the top (`T_*`, `SHEEN_*`, `TAG_TEXT`, `STATUS_MSG`, …).
- Layout: `compute_layout` — the final block (logo + tagline 1 + blank 1 +
  prompt 1) is anchored near the top with `TOP_MARGIN` blank rows above the
  logo (default 2) and centered horizontally per line.

## Tests

`tests/pty_test.py` (Python 3 stdlib only) runs `intro.sh` inside a real
pseudo-terminal with a small ANSI screen emulator:

```bash
python3 tests/pty_test.py            # all tests
python3 tests/pty_test.py sigint     # tests whose name contains "sigint"
```

It covers the welcome beat (wording, placement, default text color, username
customization and fallbacks, ~1 s duration and sheen), static/non-TTY/
`NO_COLOR`/`TERM=dumb`/small-terminal fallbacks, the full-speed and `--fast`
animation timing and final layout, all three color modes (three-shade blue
gradient logo — including live wipe/sheen shade sampling — with default-colored
text, the Linux console palette override
and restore, 16-color console glyphs, and `ter-128b`/CP437 glyph coverage
when the font is installed), exact reference art and console-safe fallback,
geometry-based logo size selection across terminals (XL/MD/SM thresholds,
1366×768 console geometry, static banner scales, resize scale switching),
keys mashed during the animation, arrow-key
drain, resize (reflow restart, startup settle race, below-minimum fallback,
prompt recentering), `Ctrl+C`/`SIGTERM`/`SIGHUP` cleanup and exit codes,
alternate-screen balance, and terminal attribute restoration.

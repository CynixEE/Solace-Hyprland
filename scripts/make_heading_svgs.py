#!/usr/bin/env python3
"""Generate the animated Solace section headings used in README.md.

Each heading is a gradient pill that matches the custom README badges, with a
flowing color wave and a subtle shine sweep. No scripts are required: the
animation uses SMIL inside the SVG, so it works when embedded as an image.
"""

from __future__ import annotations

from html import escape
from pathlib import Path

OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "headings"

PALETTE = ("#89B4FA", "#CBA6F7", "#F5C2E7", "#FAB387")
INK = "#1E1E2E"

# Widths roughly measured for DejaVu Sans Bold at 11px.
CHAR_WIDTHS = {
    "A": 8.6, "B": 8.6, "C": 8.6, "D": 9.5, "E": 7.8, "F": 7.8, "G": 9.5, "H": 9.5,
    "I": 5.2, "J": 8.6, "K": 8.6, "L": 7.8, "M": 10.3, "N": 9.5, "O": 9.5, "P": 8.6,
    "Q": 9.5, "R": 8.6, "S": 7.8, "T": 7.8, "U": 8.6, "V": 8.6, "W": 12.0, "X": 8.6,
    "Y": 10.3, "Z": 7.8, "&": 9.5, "'": 3.0, " ": 4.0, ".": 3.0, ",": 3.0,
}

SIZES = {
    "main": {"height": 42, "font": 18, "pad": 26, "rx": 21, "tracking": 1.6},
    "sub": {"height": 34, "font": 13, "pad": 20, "rx": 17, "tracking": 1.2},
}

HEADINGS = [
    ("about-solace", "About Solace", "main"),
    ("why-it-stays-light", "Why It Stays Light", "sub"),
    ("showcase", "Showcase", "main"),
    ("stack", "Stack", "main"),
    ("keybinds", "Keybinds", "main"),
    ("whats-inside", "What's Inside", "main"),
    ("installation", "Installation", "main"),
    ("install-script", "Install Script", "sub"),
    ("manual-installation", "Manual Installation", "sub"),
    ("uninstall", "Uninstall", "sub"),
    ("credits", "Credits & Inspiration", "main"),
    ("license", "License", "main"),
]


def text_width(text: str, font: int, tracking: float) -> int:
    scale = font / 11.0
    base = sum(CHAR_WIDTHS.get(ch, 8.6) for ch in text) * scale
    return int(round(base + tracking * (len(text) - 1)))


def heading_svg(label: str, size: str) -> str:
    cfg = SIZES[size]
    text = label.upper()
    tw = text_width(text, cfg["font"], cfg["tracking"])
    width = cfg["pad"] * 2 + tw
    height = cfg["height"]
    rx = cfg["rx"]
    font = cfg["font"]
    tracking = cfg["tracking"]
    # Center the uppercase cap height (about 0.72em) inside the pill.
    baseline = round((height + font * 0.72) / 2, 1)
    dur = 8.0
    n = len(PALETTE)

    stops = []
    for i in range(n + 1):
        color = PALETTE[i % n]
        values = ";".join(PALETTE[(i + j) % n] for j in range(n + 1))
        stops.append(
            f'      <stop offset="{i / n:.2f}" stop-color="{color}">\n'
            f'        <animate attributeName="stop-color" values="{values}" '
            f'dur="{dur}s" repeatCount="indefinite"/>\n'
            f"      </stop>"
        )
    stops_svg = "\n".join(stops)

    safe_label = escape(label, quote=True)
    safe_text = escape(text, quote=True)
    shine_start = -140
    shine_end = width + 120

    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}" role="img" aria-label="{safe_label}">
  <title>{safe_label}</title>
  <defs>
    <linearGradient id="flow" x1="0" y1="0" x2="1" y2="0">
{stops_svg}
    </linearGradient>
    <linearGradient id="gloss" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#ffffff" stop-opacity="0.34"/>
      <stop offset="0.55" stop-color="#ffffff" stop-opacity="0.06"/>
      <stop offset="1" stop-color="#000000" stop-opacity="0.10"/>
    </linearGradient>
    <clipPath id="pill">
      <rect width="{width}" height="{height}" rx="{rx}"/>
    </clipPath>
  </defs>
  <g clip-path="url(#pill)">
    <rect width="{width}" height="{height}" fill="url(#flow)"/>
    <rect width="{width}" height="{height}" fill="url(#gloss)"/>
    <g transform="skewX(-20)">
      <rect y="-12" width="64" height="{height + 24}" fill="#ffffff" fill-opacity="0.24">
        <animate attributeName="x" values="{shine_start};{shine_end}" dur="5.5s" repeatCount="indefinite"/>
      </rect>
    </g>
  </g>
  <rect x="0.6" y="0.6" width="{width - 1.2}" height="{height - 1.2}" rx="{rx - 0.6}" fill="none" stroke="#ffffff" stroke-opacity="0.38" stroke-width="1.2"/>
  <text x="50%" y="{baseline}" text-anchor="middle" font-family="'DejaVu Sans', Verdana, Geneva, sans-serif" font-weight="bold" font-size="{font}" fill="{INK}" letter-spacing="{tracking}" textLength="{tw}" lengthAdjust="spacing">{safe_text}</text>
</svg>
"""


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for slug, label, size in HEADINGS:
        path = OUT_DIR / f"{slug}.svg"
        path.write_text(heading_svg(label, size), encoding="utf-8")
        print(f"wrote {path.name}: {label}")


if __name__ == "__main__":
    main()

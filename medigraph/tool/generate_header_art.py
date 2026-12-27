"""Generate MediGraph's original, decorative SVG header illustrations."""

from pathlib import Path

OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "illustrations" / "headers"
VIOLET = "#5B3DF5"
PINK = "#FF6B8A"
TEAL = "#14B8A6"
AMBER = "#FFB020"


def stroke(path, color=VIOLET):
    return (f'<path d="{path}" fill="none" stroke="{color}" stroke-width="3" '
            'stroke-linecap="round" stroke-linejoin="round"/>')


def circle(x, y, radius, color):
    return f'<circle cx="{x}" cy="{y}" r="{radius}" fill="{color}"/>'


# Motifs are drawn in a 40 by 40 coordinate space inside the white badge.
BADGES = {
    "sign_in": circle(20, 12, 7, PINK) + stroke("M7 34c1-12 25-12 26 0"),
    "code": stroke("M6 12h28v18H6z M11 18h3m5 0h3m5 0h3 M12 25h16"),
    "add_document": stroke("M11 5h14l7 8v22H11z M25 5v9h7 M16 23h12 M22 17v13"),
    "documents": stroke("M9 10h20v25H9z M14 5h20v25 M14 18h10 M14 24h10"),
    "source": stroke("M10 5h20v30H10z M15 13h10 M15 19h10") + stroke("M15 27l4 4 8-9", PINK),
    "visit": stroke("M10 6v10a9 9 0 0018 0V6 M6 6h8 M24 6h8 M19 26v3a7 7 0 0014 0v-4") + circle(33, 23, 3, PINK),
    "family": circle(20, 12, 6, PINK) + circle(8, 17, 4, AMBER) + circle(32, 17, 4, TEAL) + stroke("M9 33c0-12 22-12 22 0 M3 31c0-6 4-9 8-9 M29 22c5 0 8 4 8 9"),
    "member": circle(15, 12, 7, PINK) + stroke("M3 34c0-13 23-15 25-3 M31 15v13 M25 21h12"),
    "insurance": stroke("M20 4l13 5v11c0 8-7 13-13 16C14 33 7 28 7 20V9z") + stroke("M14 20l4 4 8-9", PINK),
    "emergency": stroke("M20 35S5 25 5 15c0-9 11-12 15-4 4-8 15-5 15 4 0 10-15 20-15 20z", PINK) + stroke("M12 20h5l3-6 4 12 3-6h4"),
    "settings": stroke("M8 11h24 M8 20h24 M8 29h24") + circle(15, 11, 4, PINK) + circle(25, 20, 4, PINK) + circle(18, 29, 4, PINK),
    "reminders": stroke("M9 27h22l-4-5v-7a7 7 0 00-14 0v7z M16 32c2 4 6 4 8 0 M20 5v3", PINK),
    "voice": stroke("M15 10a5 5 0 0110 0v11a5 5 0 01-10 0z M9 19v2a11 11 0 0022 0v-2 M20 32v5 M14 37h12"),
    "mic_off": stroke("M15 12v-2a5 5 0 0110 0v8 M15 19v2a5 5 0 008 4 M9 19v2a11 11 0 0019 8 M20 32v5 M14 37h12") + stroke("M5 5l30 30", PINK),
    "offline": stroke("M4 15c9-10 23-10 32 0 M10 21c6-7 14-7 20 0 M16 27c3-3 5-3 8 0") + circle(20, 33, 2, PINK) + stroke("M5 5l30 30", PINK),
    "error": stroke("M20 5L3 34h34z", PINK) + stroke("M20 14v10") + circle(20, 29, 2, VIOLET),
    "delete": stroke("M8 10h24 M14 10V6h12v4 M11 13l2 22h14l2-22 M17 17v12 M23 17v12", PINK),
    "compare": stroke("M7 33V19h7v14 M17 33V8h7v25 M27 33V14h7v19", VIOLET) + stroke("M5 35h31", PINK),
    "default": stroke("M8 20h24 M20 8v24") + circle(8, 20, 4, PINK) + circle(32, 20, 4, TEAL),
}


def badge(motif):
    return (circle(80, 48, 38, "#A69AF7") + circle(80, 48, 32, "#FFFFFF") +
            f'<g transform="translate(60 28)">{motif}</g>')


SPECIAL = {
    "knowledge_graph": (
        '<g stroke="#FFFFFF" stroke-width="1.8" stroke-dasharray="4 3" fill="none">'
        '<path d="M31 49L76 17 128 30 88 78 31 49 128 30 M76 17l12 61"/></g>'
        + circle(31, 49, 12, TEAL) + circle(76, 17, 11, AMBER)
        + circle(128, 30, 12, PINK) + circle(88, 78, 11, "#C9C2F5")
    ),
    "trend_chart": (
        '<path d="M19 71H142 M19 47H142 M19 23H142" stroke="#A69AF7" stroke-dasharray="3 4"/>'
        '<path d="M20 65L49 44 70 52 102 25 122 34 141 16" fill="none" '
        'stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>'
        + circle(49, 44, 4, TEAL) + circle(102, 25, 4, PINK) + circle(141, 16, 4, AMBER)
    ),
    "scanning_report": (
        '<rect x="55" y="7" width="50" height="82" rx="5" fill="#FFFFFF"/>'
        + stroke("M64 20h31 M64 29h23 M64 59h31 M64 67h25 M64 75h20", "#C9C2F5")
        + stroke("M63 42h33", TEAL)
    ),
    "voice_waveform": (
        '<g stroke="#FFFFFF" stroke-width="4" stroke-linecap="round">'
        + "".join(f'<path d="M{x} {48-h}v{2*h}"/>' for x, h in
                  zip(range(26, 138, 8), [5, 10, 17, 9, 23, 32, 17, 26, 35, 19, 12, 21, 10, 5]))
        + '</g>'
    ),
    "progress_ring": (
        '<circle cx="80" cy="48" r="32" fill="none" stroke="#A69AF7" stroke-width="6"/>'
        '<circle cx="80" cy="48" r="32" fill="none" stroke="#5EEAD4" stroke-width="6" '
        'stroke-linecap="round" stroke-dasharray="152 201" transform="rotate(-90 80 48)"/>'
        '<path d="M66 49l10 10 20-23" fill="none" stroke="#FFFFFF" stroke-width="3" '
        'stroke-linecap="round" stroke-linejoin="round"/>'
    ),
}


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for name, art in {**{key: badge(value) for key, value in BADGES.items()}, **SPECIAL}.items():
        svg = ('<svg xmlns="http://www.w3.org/2000/svg" width="160" height="96" '
               f'viewBox="0 0 160 96">{art}</svg>\n')
        (OUTPUT / f"{name}.svg").write_text(svg, encoding="utf-8")


if __name__ == "__main__":
    main()

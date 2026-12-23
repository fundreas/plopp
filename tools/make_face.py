#!/usr/bin/env python3
"""Writes the three face images (assets/character/face_*.svg), a drawn portrait.

    python3 tools/make_face.py [output folder]

The proportions (head and hair outline, hairline, eyes, nose, mouth, beard) were measured on
photos, in a 900 x 1200 frame with the pupils at (304, 576) and (602, 576). All three images
share one base, so the pimples stay put when the expression changes; only brows, eyes, mouth and
extras differ.
"""
import math
import random
import sys
from pathlib import Path

W, H, CX = 900, 1200, 453
INK = "#4a2c1d"
SKIN = "#f8d0b8"
SKIN_SHADE = "#efb99f"
NECK = "#ecb79d"
LINE_SHADE = "#d9977a"
HAIR = "#ea873b"
HAIR_BACK = "#c96c28"
HAIR_DARK = "#b05a1e"
HAIR_LIGHT = "#f8b06a"
BROW = "#d98440"
LIP = "#dd9a90"
LIP_LOW = "#e9aea3"
LIP_EDGE = "#c98078"
HOOD = "#6f6c4b"
HOOD_DARK = "#45432d"

FACE = (
    "M 128 520 C 118 620 122 720 134 800 C 154 890 200 985 258 1046"
    " C 312 1098 384 1118 453 1118 C 522 1118 594 1098 648 1046"
    " C 706 985 752 890 772 800 C 784 720 788 620 778 520"
    " C 770 300 640 180 453 180 C 266 180 136 300 128 520 Z"
)
HAIR_OUTER = [
    [(96, 650), (88, 560), (96, 450), (124, 335), (156, 238), (204, 198), (262, 180), (322, 158),
     (366, 128), (402, 94), (470, 80), (540, 62), (600, 52)],
    [(600, 52), (618, 88), (612, 118), (650, 140), (704, 154)],
    [(704, 154), (696, 190), (738, 232), (758, 290), (790, 360), (818, 430), (832, 500), (826, 575),
     (810, 650)],
]
HAIRLINE = [
    (788, 650), (784, 560), (764, 470), (737, 400), (700, 330), (655, 268), (600, 230), (530, 213),
    (453, 214), (380, 222), (310, 242), (250, 282), (200, 342), (165, 420), (140, 500), (126, 580),
    (122, 650),
]


def spline(points: list, start: bool = True) -> str:
    """A smooth path through the points (Catmull-Rom as cubic Beziers)."""
    out = [f"M {points[0][0]} {points[0][1]}"] if start else []
    for i in range(len(points) - 1):
        p0 = points[max(i - 1, 0)]
        p1, p2 = points[i], points[i + 1]
        p3 = points[min(i + 2, len(points) - 1)]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        out.append(f"C {c1[0]:.0f} {c1[1]:.0f} {c2[0]:.0f} {c2[1]:.0f} {p2[0]} {p2[1]}")
    return " ".join(out)


def mirror(fragment: str) -> str:
    return f'<g transform="matrix(-1 0 0 1 {2 * CX} 0)">{fragment}</g>\n'


def both(fragment: str) -> str:
    return fragment + "\n" + mirror(fragment)


def line(d: str, colour: str = INK, width: float = 7, opacity: float = 1) -> str:
    return (
        f'<path d="{d}" fill="none" stroke="{colour}" stroke-width="{width}"'
        f' stroke-linecap="round" stroke-linejoin="round" opacity="{opacity}"/>\n'
    )


def shape(d: str, fill: str, opacity: float = 1, stroke: str = "none", width: float = 0) -> str:
    return (
        f'<path d="{d}" fill="{fill}" opacity="{opacity}" stroke="{stroke}"'
        f' stroke-width="{width}" stroke-linejoin="round"/>\n'
    )


def stubble() -> str:
    rng = random.Random(11)
    ticks = []
    while len(ticks) < 150:
        x, y = rng.uniform(140, 766), rng.uniform(800, 1112)
        dx = abs(x - CX)
        if dx < 128 and 878 < y < 976:  # the lips
            continue
        edge = 834 + (dx / 150) ** 2 * 40 if dx < 150 else 985 - (dx - 153) * 1.32
        if y < edge + 6:
            continue
        angle = math.pi / 2 + (x - CX) / 700 + rng.uniform(-0.45, 0.45)
        length = rng.uniform(7, 12)
        ticks.append(f"M {x:.0f} {y:.0f} l {math.cos(angle) * length:.1f} {math.sin(angle) * length:.1f}")
    return line(" ".join(ticks), HAIR_DARK, 3.2, 0.55)


def freckles() -> str:
    rng = random.Random(5)
    dots = []
    for cx, cy, rx, ry, count in ((250, 740, 80, 46, 12), (656, 740, 80, 46, 12), (CX, 668, 60, 30, 7)):
        for _ in range(count):
            angle, dist = rng.uniform(0, math.tau), math.sqrt(rng.random())
            dots.append(
                f'<circle cx="{cx + math.cos(angle) * rx * dist:.0f}"'
                f' cy="{cy + math.sin(angle) * ry * dist:.0f}" r="{rng.uniform(3, 4.6):.1f}"/>'
            )
    return f'<g fill="#d68f62" opacity="0.6">{"".join(dots)}</g>\n'


def base() -> str:
    outer = spline(HAIR_OUTER[0]) + " " + " ".join(spline(part, False) for part in HAIR_OUTER[1:])
    hairline = spline(HAIRLINE, False)
    hood = (
        shape("M 30 1200 Q 50 1105 175 1072 Q 240 1052 268 1068 Q 300 1135 345 1200 Z", HOOD, 1, HOOD_DARK, 8)
        + line("M 110 1200 Q 130 1130 200 1100", HOOD_DARK, 6)
        + line("M 300 1150 Q 296 1176 300 1200", HOOD_DARK, 9)
    )
    ear = (
        shape("M 134 640 C 100 620 80 662 88 722 C 95 782 118 818 140 800 Z", SKIN, 1, INK, 8)
        + line("M 122 668 C 104 668 104 716 110 742 C 114 762 122 772 130 770", LINE_SHADE, 5)
    )
    return (
        "<defs>\n"
        f'<clipPath id="face"><path d="{FACE}"/></clipPath>\n'
        '<radialGradient id="blush"><stop offset="0" stop-color="#f0888a" stop-opacity="0.4"/>'
        '<stop offset="1" stop-color="#f0888a" stop-opacity="0"/></radialGradient>\n'
        "</defs>\n"
        "<!-- neck, hoodie -->\n"
        + shape("M 250 1000 L 656 1000 L 664 1200 L 242 1200 Z", NECK)
        + both(hood)
        + "<!-- hair behind the ears -->\n"
        + shape(f"{outer} L 800 720 L 106 720 Z", HAIR_BACK, 1, INK, 8)
        + "<!-- ears -->\n"
        + both(ear)
        + "<!-- face: shaded on one side, lit from the right -->\n"
        + shape(FACE, SKIN_SHADE)
        + '<g clip-path="url(#face)">\n'
        + f'<path d="{FACE}" fill="{SKIN}" transform="translate(40 -14)"/>\n'
        + both('<ellipse cx="236" cy="770" rx="100" ry="62" fill="url(#blush)"/>')
        + "<!-- beard: stubble along the jaw, fuller moustache and chin -->\n"
        + shape(
            "M 100 790 L 158 790 C 185 880 240 950 300 985 C 320 960 330 930 338 900"
            " C 345 860 390 836 430 832 Q 453 846 476 832 C 516 836 561 860 568 900"
            " C 576 930 586 960 606 985 C 666 950 721 880 748 790 L 806 790 L 806 1200 L 100 1200 Z",
            HAIR,
            0.36,
        )
        + shape(
            "M 334 912 C 345 860 390 836 430 832 Q 453 846 476 832 C 516 836 561 860 572 912"
            " C 540 878 500 870 453 876 C 406 870 366 878 334 912 Z",
            HAIR,
            0.4,
        )
        + '<ellipse cx="453" cy="1070" rx="128" ry="74" fill="%s" opacity="0.3"/>\n' % HAIR
        + '<ellipse cx="453" cy="992" rx="74" ry="15" fill="%s" opacity="0.6"/>\n' % SKIN
        + stubble()
        + "</g>\n"
        + line(FACE, INK, 8)
        + "<!-- hair: swept up and to the side, high temples -->\n"
        + shape(f"{outer} L {HAIRLINE[0][0]} {HAIRLINE[0][1]} {hairline} Z", HAIR, 1, INK, 8)
        + line(
            "M 112 590 Q 106 450 152 330 M 176 380 Q 196 270 290 204 M 300 244 Q 344 176 440 118"
            " M 420 216 Q 476 140 580 78 M 540 214 Q 600 176 676 166 M 664 276 Q 716 246 722 204"
            " M 730 396 Q 776 380 772 310 M 776 540 Q 812 520 812 450",
            HAIR_DARK,
            6,
            0.8,
        )
        + line(
            "M 136 420 Q 150 320 206 250 M 250 230 Q 300 180 372 156 M 372 180 Q 430 120 520 90"
            " M 500 180 Q 560 130 620 126 M 620 216 Q 670 196 700 200 M 760 330 Q 790 380 800 440",
            HAIR_LIGHT,
            7,
        )
        + line(
            "M 402 94 Q 408 64 396 44 M 540 62 Q 560 36 590 30 M 704 154 Q 736 150 752 166"
            " M 96 450 Q 74 420 70 396 M 832 500 Q 852 470 852 440 M 262 180 Q 258 150 240 136",
            HAIR,
            4,
        )
        + freckles()
        + "<!-- nose -->\n"
        + shape("M 418 600 Q 404 690 388 742 Q 372 770 384 792 Q 410 760 424 700 Q 432 640 418 600 Z", SKIN_SHADE, 0.9)
        + '<ellipse cx="482" cy="690" rx="11" ry="54" fill="#ffffff" opacity="0.4"/>\n'
        + '<ellipse cx="470" cy="762" rx="20" ry="13" fill="#ffffff" opacity="0.45"/>\n'
        + line("M 388 740 C 364 762 370 798 400 802 Q 428 792 453 808 Q 478 792 506 802 C 536 798 542 762 518 740")
        + both(f'<ellipse cx="414" cy="784" rx="12" ry="6" fill="{INK}" opacity="0.85" transform="rotate(-12 414 784)"/>')
    )


def eye(key: str, cx: float, inner: int, top: float, bottom: float, iris: float, look: float = 0) -> str:
    """`inner` is +1 when the nose is to the right of this eye."""
    ox, ix = cx - 66 * inner, cx + 76 * inner
    a, b = cx - 34 * inner, cx + 40 * inner
    upper = f"M {ox} 584 C {a} {584 - top * 1.3:.0f} {b} {584 - top * 1.3:.0f} {ix} 588"
    lower = f"C {b} {588 + bottom * 1.3:.0f} {a} {588 + bottom * 1.3:.0f} {ox} 584"
    crease = f"M {ox + 6 * inner} {566 - top * 0.4:.0f} C {a} {560 - top * 1.3:.0f} {b} {562 - top * 1.3:.0f} {ix - 14 * inner} 566"
    px = cx + look
    return (
        f'<clipPath id="eye_{key}"><path d="{upper} {lower} Z"/></clipPath>\n'
        + shape(f"{upper} {lower} Z", "#fdfbf6")
        + f'<g clip-path="url(#eye_{key})">'
        f'<ellipse cx="{cx}" cy="{566 - top}" rx="80" ry="22" fill="#c9b3a8" opacity="0.5"/>'
        f'<circle cx="{px}" cy="576" r="{iris}" fill="#83a5c2" stroke="#496c8a" stroke-width="5"/>'
        f'<circle cx="{px}" cy="576" r="{iris * 0.44:.1f}" fill="#1d2832"/>'
        f'<circle cx="{px + iris * 0.42:.1f}" cy="{576 - iris * 0.42:.1f}" r="{iris * 0.24:.1f}" fill="#ffffff"/>'
        "</g>\n"
        + line(crease, LINE_SHADE, 5)
        + line(f"M {ix} 588 {lower}", INK, 4, 0.5)
        + line(upper, INK, 9)
    )


def brow(d: str) -> str:
    return shape(d, BROW, 1, BROW, 6)


def lips(upper: str, lower: str) -> str:
    return shape(upper, LIP, 1, LIP_EDGE, 3) + shape(lower, LIP_LOW, 1, LIP_EDGE, 3)


def neutral() -> str:
    return (
        "<!-- brows -->\n"
        + both(brow("M 206 520 Q 290 486 404 506 L 402 494 Q 290 470 206 520 Z"))
        + "<!-- eyes -->\n"
        + eye("l", 304, 1, 39, 23, 35, 3)
        + eye("r", 602, -1, 39, 23, 35, -3)
        + "<!-- mouth: closed, a small smile -->\n"
        + lips(
            "M 350 910 C 390 898 426 882 441 887 Q 453 894 465 887 C 480 882 516 898 556 910 Q 453 930 350 910 Z",
            "M 368 918 Q 453 934 538 918 C 518 956 490 964 453 964 C 416 964 388 956 368 918 Z",
        )
        + '<ellipse cx="462" cy="944" rx="30" ry="6" fill="#ffffff" opacity="0.35"/>\n'
        + line("M 342 904 Q 396 924 453 920 Q 510 924 564 904", INK, 8)
        + both(line("M 334 894 Q 344 904 338 916", INK, 5))
    )


def twitch() -> str:
    return (
        "<!-- brows pulled down, frown and nose wrinkles -->\n"
        + both(brow("M 204 496 Q 296 486 408 540 L 408 526 Q 300 466 204 496 Z"))
        + line("M 432 470 Q 420 506 434 540 M 474 470 Q 486 506 472 540 M 453 486 L 453 520", INK, 6)
        + line("M 330 420 Q 453 400 576 420", LINE_SHADE, 5)
        + line("M 424 620 Q 453 608 482 620 M 430 644 Q 453 634 476 644", LINE_SHADE, 5)
        + "<!-- narrowed eyes -->\n"
        + eye("l", 304, 1, 15, 11, 31, 3)
        + eye("r", 602, -1, 18, 12, 31, -3)
        + both(line("M 222 570 L 198 560 M 222 596 L 198 606", INK, 5))
        + "<!-- sweat drop -->\n"
        + shape("M 668 284 Q 700 338 668 360 Q 636 338 668 284 Z", "#8fd3ff", 1, INK, 6)
        + line("M 660 326 L 660 344", "#ffffff", 5)
        + "<!-- mouth: pressed together, corners down, lower lip pushed up -->\n"
        + lips(
            "M 338 946 C 380 908 420 896 453 898 C 486 896 526 908 568 946 Q 453 900 338 946 Z",
            "M 362 932 Q 453 896 544 932 Q 453 984 362 932 Z",
        )
        + line("M 326 954 C 366 908 412 900 453 902 C 494 900 540 908 580 954", INK, 9)
        + both(line("M 322 944 Q 308 962 316 984", INK, 6))
        + both(line("M 366 800 Q 328 846 318 900", LINE_SHADE, 5))
        + line("M 410 1016 Q 453 998 496 1016 M 426 1040 Q 453 1030 480 1040", HAIR_DARK, 5, 0.7)
    )


def cry() -> str:
    tear = (
        shape("M 262 612 Q 240 700 232 780 Q 234 826 258 828 Q 284 824 280 780 Q 274 700 272 612 Z", "#8fd3ff", 0.92, "#4a90c2", 4)
        + line("M 248 740 Q 244 786 250 806", "#ffffff", 5, 0.8)
    )
    mouth = "M 350 912 C 380 884 526 884 556 912 C 592 950 566 1016 453 1018 C 340 1016 314 950 350 912 Z"
    return (
        "<!-- brows up, forehead wrinkles -->\n"
        + both(brow("M 202 496 Q 270 428 402 458 L 400 446 Q 268 410 202 496 Z"))
        + line("M 320 372 Q 453 350 586 372", LINE_SHADE, 5)
        + "<!-- wide eyes -->\n"
        + eye("l", 304, 1, 52, 34, 29, 2)
        + eye("r", 602, -1, 52, 34, 29, -2)
        + "<!-- tears -->\n"
        + both(tear)
        + "<!-- mouth: wide open -->\n"
        + f'<clipPath id="mouth"><path d="{mouth}"/></clipPath>\n'
        + shape(mouth, "#6e1a26", 1, LIP, 22)
        + '<g clip-path="url(#mouth)">'
        '<rect x="372" y="880" width="162" height="34" rx="10" fill="#fbf7ea"/>'
        '<ellipse cx="453" cy="990" rx="72" ry="34" fill="#e0707e"/>'
        '<rect x="392" y="996" width="122" height="40" rx="10" fill="#fbf7ea"/>'
        + line("M 453 884 L 453 912 M 420 884 L 420 912 M 486 884 L 486 912", "#c9bfa6", 3)
        + line("M 453 998 L 453 1016 M 426 998 L 426 1016 M 480 998 L 480 1016", "#c9bfa6", 3)
        + line("M 453 962 L 453 990", "#b8505f", 4)
        + "</g>\n"
        + line(mouth, INK, 8)
        + both(line("M 366 800 Q 318 850 312 930", LINE_SHADE, 5))
    )


def main() -> None:
    folder = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/character")
    for name, expression in (("neutral", neutral), ("twitch", twitch), ("cry", cry)):
        svg = (
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}"'
            f' viewBox="0 0 {W} {H}">\n' + base() + expression() + "</svg>\n"
        )
        (folder / f"face_{name}.svg").write_text(svg)


main()

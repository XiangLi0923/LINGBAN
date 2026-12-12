"""Extract transparent, aligned game sprites from the eight supplied WebP images."""

from pathlib import Path
import sys

import cv2
import numpy as np
from PIL import Image


SOURCE = Path(sys.argv[1])
ART = Path(__file__).resolve().parent
CELL = 128


def source(prefix):
    path, = SOURCE.glob(f"{prefix}*.webp")
    return Image.open(path).convert("RGB")


def extract(image, box, mode="paper"):
    rgb = np.asarray(image.crop(box))
    lo, hi = rgb.min(2), rgb.max(2)
    chroma = hi - lo
    if mode == "dark":
        ink = chroma >= 17
    elif mode == "gray":
        ink = (chroma >= 16) | (hi < 77)
    elif mode == "glass":
        ink = (chroma >= 14) | (hi < 132)
    else:
        ink = (chroma >= 15) | (hi < 173)
    ink = cv2.morphologyEx(ink.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8))
    count, labels, stats, _ = cv2.connectedComponentsWithStats(ink, 8)
    keep = np.isin(labels, [i for i in range(1, count) if stats[i, cv2.CC_STAT_AREA] >= 65])
    if mode != "glass":
        # Keep enclosed facial highlights and panel colours. Ring openings keep real alpha.
        contours, tree = cv2.findContours(keep.astype(np.uint8), cv2.RETR_CCOMP, cv2.CHAIN_APPROX_SIMPLE)
        for i, contour in enumerate(contours):
            if tree[0][i][3] >= 0 and (mode != "paper-light" or cv2.contourArea(contour) < 450):
                cv2.drawContours(ink, contours, i, 2, cv2.FILLED)
        keep |= ink == 2
    alpha = (keep * 255).astype(np.uint8)
    sprite = Image.fromarray(np.dstack((rgb, alpha)), "RGBA")
    return sprite.crop(sprite.getbbox())


def grid(image, columns, rows):
    return [(x * image.width // columns, y * image.height // rows,
             (x + 1) * image.width // columns, (y + 1) * image.height // rows)
            for y in range(rows) for x in range(columns)]


def place(atlas, index, sprite, scale, height=116, max_width=116):
    resized = sprite.resize((min(max_width, round(sprite.width * scale)),
                             min(height, round(sprite.height * scale))), Image.Resampling.NEAREST)
    x = index % 8 * CELL + (CELL - resized.width) // 2
    y = index // 8 * CELL + 120 - resized.height
    atlas.paste(resized, (x, y))


def main():
    atlas = Image.new("RGBA", (CELL * 8, CELL * 5))
    companion = source("96a1feca")
    pets = [extract(companion, box) for box in grid(companion, 4, 4)]
    for i, sprite in enumerate(pets):
        place(atlas, i, sprite, 116 / max(max(p.size) for p in pets))

    resident = source("249a03fd")
    for i, box in enumerate(grid(resident, 4, 1)):
        left, top, right, bottom = box
        # Match by body centre, leaving room on the right for the carried light.
        sprite = extract(resident, (left, top, right, bottom), "gray")
        if i == 2:
            pad = Image.new("RGBA", (sprite.width + 126, sprite.height))
            pad.paste(sprite, (126, 0))
            sprite = pad
        place(atlas, 16 + i, sprite, 0.245)

    lamps = source("d6c3cd40")
    for i, box in enumerate(grid(lamps, 4, 1)):
        place(atlas, 20 + i, extract(lamps, box, "paper-light"), 112 / 470)
    glass = source("f5353fa7")
    place(atlas, 24, extract(glass, (150, 32, 744, 1181), "glass"), 112 / 1130)

    garden = source("6bd37edb")
    for i, box in enumerate(grid(garden, 4, 2)):
        sprite = extract(garden, box)
        place(atlas, 25 + i, sprite, 108 / max(sprite.size))

    charms = source("7d6d4044")
    for i, box in enumerate(grid(charms, 2, 1)):
        sprite = extract(charms, box, "dark")
        place(atlas, 33 + i, sprite, 108 / max(sprite.size))

    atlas.save(ART / "sprites.png", optimize=True)
    source("dac8224b").save(ART / "home.png", optimize=True)
    source("d0398989").save(ART / "garden.png", optimize=True)


if __name__ == "__main__":
    main()

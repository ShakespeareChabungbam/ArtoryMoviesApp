"""Create the Artory cinema-ribbon mark used by every platform launcher icon.

Requires Pillow. Run `dart run flutter_launcher_icons` after generating the
source icon to refresh platform-specific sizes and icon catalogs.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter


def main():
    root = Path(__file__).resolve().parents[1]
    scale = 2
    side = 1024 * scale

    # Full-bleed velvet, so macOS supplies its own native rounded icon mask.
    image = Image.new("RGB", (side, side))
    pixels = image.load()
    top = (24, 12, 18)
    bottom = (8, 9, 13)
    for y in range(side):
        t = y / (side - 1)
        row = tuple(round(a + (b - a) * t) for a, b in zip(top, bottom))
        for x in range(side):
            pixels[x, y] = row

    # Diffused red light, rather than a second rounded square or hard border.
    glow = Image.new("RGBA", (side, side))
    ImageDraw.Draw(glow).ellipse(
        (170 * scale, 55 * scale, 870 * scale, 990 * scale),
        fill=(193, 11, 35, 86),
    )
    glow = glow.filter(ImageFilter.GaussianBlur(120 * scale))
    image = Image.alpha_composite(image.convert("RGBA"), glow)

    def polygon_mask(points):
        mask = Image.new("L", (side, side))
        draw_mask = ImageDraw.Draw(mask)
        draw_mask.polygon([(x * scale, y * scale) for x, y in points], fill=255)
        return mask

    def gradient_polygon(points, start, middle, end):
        mask = polygon_mask(points)
        gradient = Image.new("RGB", (1, side))
        colors = gradient.load()
        for y in range(side):
            t = y / (side - 1)
            if t < 0.46:
                mix = t / 0.46
                stops = (start, middle)
            else:
                mix = (t - 0.46) / 0.54
                stops = (middle, end)
            colors[0, y] = tuple(
                round(a + (b - a) * mix) for a, b in zip(*stops)
            )
        image.paste(gradient.resize((side, side)), (0, 0), mask)

    left = [(202, 830), (401, 230), (500, 230), (344, 830)]
    bridge = [(345, 588), (625, 588), (682, 728), (298, 728)]
    right = [(401, 230), (500, 230), (810, 830), (645, 830)]

    # Offset, deep-crimson folded edges provide just enough dimensionality.
    for points in (left, bridge, right):
        shadow = [(x + 13, y + 18) for x, y in points]
        image.paste((50, 3, 13, 190), (0, 0), polygon_mask(shadow))

    gradient_polygon(left, (255, 83, 91), (241, 35, 52), (182, 7, 25))
    gradient_polygon(bridge, (255, 66, 78), (226, 18, 39), (155, 5, 22))
    gradient_polygon(right, (245, 41, 57), (204, 11, 32), (121, 3, 19))

    # A subtle highlight on the folded leading edge gives the monogram a
    # polished, cinematic sheen while keeping the silhouette unmistakably A.
    highlight = Image.new("RGBA", (side, side))
    highlight_draw = ImageDraw.Draw(highlight)
    highlight_draw.line(
        [(403 * scale, 235 * scale), (212 * scale, 816 * scale)],
        fill=(255, 191, 187, 94),
        width=3 * scale,
    )
    highlight = highlight.filter(ImageFilter.GaussianBlur(2 * scale))
    image = Image.alpha_composite(image, highlight)

    # The play cue is carved into the dark counter of the A, not bolted on.
    draw = ImageDraw.Draw(image)
    draw.polygon(
        [(449 * scale, 450 * scale),
         (482 * scale, 477 * scale),
         (449 * scale, 504 * scale)],
        fill=(255, 225, 220, 230),
    )

    image.convert("RGB").resize(
        (1024, 1024), Image.Resampling.LANCZOS
    ).save(root / "assets/icon.png", optimize=True)


if __name__ == "__main__":
    main()

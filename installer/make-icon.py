"""Regenerate app.ico / HYP Tweaks.ico / setup.ico from icon-source.webp.

Usage:  python installer/make-icon.py
Writes installer/app.ico, HYP Tweaks.ico, installer/setup.ico (the installer icon,
with a small download badge) and the hyp-*-256.png previews.
"""
import os
import struct
from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(HERE, "icon-source.webp")
SIZES = [16, 20, 24, 32, 40, 48, 64, 128, 256]
MASTER = 1024
FILL = 0.76         # the glyph's width as a fraction of the tile, leaving even padding
CORNER = 0.23       # rounded-corner radius as a fraction of the tile
GLYPH_THRESHOLD = 150  # only the solid neon glyph, not the background glow
CENTRE_TOLERANCE = 0.015  # max glyph offset from the tile centre, as a fraction
BADGE_SCALE = 0.44     # download badge diameter, as a fraction of the tile
BADGE_CENTRE = 0.70    # badge centre, as a fraction of the tile from the left/top


def glyph_box(img):
    """Bounding box of the solid neon H.

    The art is a bright red wash on dark, so a low threshold pulls in the glow and
    the vignette; this keeps only the saturated stroke.
    """
    r, g, b = img.convert("RGB").split()
    bright = r.point(lambda v: 255 if v > GLYPH_THRESHOLD else 0)
    # red has to dominate green and blue, which drops the dim background wash
    red_g = ImageChops.subtract(r, g).point(lambda v: 255 if v > 90 else 0)
    red_b = ImageChops.subtract(r, b).point(lambda v: 255 if v > 90 else 0)
    mask = ImageChops.darker(bright, ImageChops.darker(red_g, red_b))
    return mask.getbbox()


def square_crop(img):
    """Square crop that sits the glyph dead centre with even padding all round.

    The crop is centred on the glyph's own bounding box, so the H has the same
    clearance left and right and top and bottom instead of being pushed against
    the tile edges by the old glyph-width crop.
    """
    box = glyph_box(img)
    if not box:
        return img, (0, 0, 0, 0)
    l, t, rt, b = box
    cx = (l + rt) / 2.0
    cy = (t + b) / 2.0
    side = int(round(max(rt - l, b - t) / FILL))
    w, h = img.size
    side = min(side, w, h)
    left = int(round(cx - side / 2.0))
    top = int(round(cy - side / 2.0))
    # keep the crop inside the source: the glyph stays centred because the margin
    # around it is never tighter than the shortest side of the art
    left = max(0, min(left, w - side))
    top = max(0, min(top, h - side))
    return img.crop((left, top, left + side, top + side)), (l, t, rt, b)


def rounded_tile(img, radius_frac=CORNER):
    """Apply a rounded-rect alpha mask matching the Windows icon silhouette."""
    size = img.size[0]
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, size - 1, size - 1], radius=int(size * radius_frac), fill=255)
    out = img.copy()
    out.putalpha(mask)
    return out


def download_badge(img):
    """Overlay a small download badge (arrow into a tray) on the bottom-right.

    The badge is drawn at 4x and shrunk down so its ring and arrow stay clean at
    16-32 px, and it is clipped to the tile silhouette so it cannot poke out of
    the rounded corner.
    """
    size = img.size[0]
    ss = 4
    big = size * ss
    layer = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    diam = BADGE_SCALE * big
    r = diam / 2.0
    cx = cy = BADGE_CENTRE * big
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(15, 15, 19, 255))
    ring = max(1, int(round(big * 0.012)))
    d.ellipse([cx - r + ring / 2.0, cy - r + ring / 2.0,
               cx + r - ring / 2.0, cy + r - ring / 2.0],
              outline=(255, 255, 255, 235), width=ring)

    white = (255, 255, 255, 255)
    u = diam  # all arrow geometry is expressed in badge diameters
    # shaft
    d.rectangle([cx - 0.070 * u, cy - 0.30 * u, cx + 0.070 * u, cy + 0.01 * u],
                fill=white)
    # head
    d.polygon([(cx - 0.21 * u, cy - 0.01 * u), (cx + 0.21 * u, cy - 0.01 * u),
               (cx, cy + 0.25 * u)], fill=white)
    # tray
    d.rounded_rectangle([cx - 0.25 * u, cy + 0.33 * u,
                         cx + 0.25 * u, cy + 0.42 * u],
                        radius=0.05 * u, fill=white)

    badge = layer.resize((size, size), Image.LANCZOS)
    out = Image.alpha_composite(img, badge)
    # keep the tile's rounded corner: nothing may stick out of the silhouette
    out.putalpha(ImageChops.darker(out.getchannel("A"), img.getchannel("A")))
    return out


def dib_frame(im):
    """32-bit BMP (DIB) icon frame with the legacy 1-bit AND mask."""
    w, h = im.size
    px = im.load()
    header = struct.pack("<IiiHHIIiiII", 40, w, h * 2, 1, 32, 0, 0, 0, 0, 0, 0)
    rows = []
    for y in range(h - 1, -1, -1):
        row = bytearray()
        for x in range(w):
            r, g, b, a = px[x, y]
            row += bytes((b, g, r, a))
        rows.append(bytes(row))
    mask_stride = ((w + 31) // 32) * 4
    mask = bytearray()
    for y in range(h - 1, -1, -1):
        bits = bytearray(mask_stride)
        for x in range(w):
            if px[x, y][3] == 0:
                bits[x // 8] |= 0x80 >> (x % 8)
        mask += bits
    return header + b"".join(rows) + bytes(mask)


def png_frame(im):
    import io
    buf = io.BytesIO()
    im.save(buf, format="PNG", optimize=True)
    return buf.getvalue()


def write_ico(path, frames):
    blobs = []
    for size, im in frames:
        blobs.append((size, png_frame(im) if size >= 128 else dib_frame(im)))
    out = bytearray(struct.pack("<HHH", 0, 1, len(blobs)))
    offset = 6 + 16 * len(blobs)
    dirs = bytearray()
    for size, blob in blobs:
        dim = 0 if size >= 256 else size
        dirs += struct.pack("<BBBBHHII", dim, dim, 0, 0, 1, 32, len(blob), offset)
        offset += len(blob)
    out += dirs
    for _, blob in blobs:
        out += blob
    with open(path, "wb") as f:
        f.write(out)


def check(tile):
    """Fail the build if the glyph is not centred or runs into the tile edge."""
    box = glyph_box(tile.convert("RGB"))
    if not box:
        raise SystemExit("could not find the H in the generated tile")
    size = tile.size[0]
    l, t, rt, b = box
    dx = ((l + rt) / 2.0 - (size - 1) / 2.0) / size
    dy = ((t + b) / 2.0 - (size - 1) / 2.0) / size
    margin = min(l, t, size - 1 - rt, size - 1 - b) / size
    print("glyph centre offset: %.2f%% x, %.2f%% y | nearest edge margin: %.1f%%"
          % (dx * 100, dy * 100, margin * 100))
    if abs(dx) > CENTRE_TOLERANCE or abs(dy) > CENTRE_TOLERANCE:
        raise SystemExit("the glyph is not centred in the icon")
    if margin < 0.05:
        raise SystemExit("the glyph runs into the edge of the icon")


def main():
    src = Image.open(SRC).convert("RGBA")
    cropped, box = square_crop(src)
    print("source glyph box:", box)
    glyph = cropped.resize((MASTER, MASTER), Image.LANCZOS)
    tile = rounded_tile(glyph)
    check(tile)

    def frames_for(base):
        out = []
        for s in SIZES:
            f = base.resize((s, s), Image.LANCZOS)
            if s <= 48:  # crisper edges at small sizes
                f = f.filter(ImageFilter.UnsharpMask(radius=0.6, percent=60, threshold=0))
            out.append((s, f))
        return out

    tile.resize((256, 256), Image.LANCZOS).save(os.path.join(HERE, "hyp-icon-256.png"))

    ico = os.path.join(HERE, "app.ico")
    write_ico(ico, frames_for(tile))
    with open(ico, "rb") as f:
        data = f.read()
    with open(os.path.join(ROOT, "HYP Tweaks.ico"), "wb") as f:
        f.write(data)

    im = Image.open(ico)
    print("wrote", ico, os.path.getsize(ico), "bytes, sizes:",
          sorted(im.info["sizes"]))

    # the installer gets the same tile with a small download badge
    badged = tile.copy()
    setup_frames = []
    for s in SIZES:
        f = badged.resize((s, s), Image.LANCZOS)
        if s <= 48:
            f = f.filter(ImageFilter.UnsharpMask(radius=0.6, percent=60, threshold=0))
        setup_frames.append((s, download_badge(f)))
    setup_badged = download_badge(badged.resize((MASTER, MASTER), Image.LANCZOS))
    setup_badged.resize((256, 256), Image.LANCZOS).save(
        os.path.join(HERE, "hyp-setup-icon-256.png"))
    setup_ico = os.path.join(HERE, "setup.ico")
    write_ico(setup_ico, setup_frames)
    im = Image.open(setup_ico)
    print("wrote", setup_ico, os.path.getsize(setup_ico), "bytes, sizes:",
          sorted(im.info["sizes"]))


if __name__ == "__main__":
    main()

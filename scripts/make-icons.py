"""Genera los iconos de la app (web, Android y Windows) con la marca Forno Urbano."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "app"

ROJO = (198, 40, 40, 255)
ROJO_OSC = (142, 27, 27, 255)
AMARILLO = (246, 166, 9, 255)
QUESO = (255, 209, 102, 255)
CREMA = (255, 246, 236, 255)
VERDE = (18, 140, 74, 255)


def icon(size: int, maskable: bool = False) -> Image.Image:
    s = 1024
    img = Image.new("RGBA", (s, s), ROJO)
    d = ImageDraw.Draw(img)
    # fondo degradado simple: banda inferior más oscura
    d.rectangle([0, int(s * 0.62), s, s], fill=ROJO_OSC)
    if not maskable:
        # esquinas redondeadas
        mask = Image.new("L", (s, s), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, s, s], radius=220, fill=255)
        img.putalpha(mask)

    scale = 0.78 if maskable else 0.86
    c = s / 2
    r = s * scale / 2
    # masa (crust)
    d.ellipse([c - r, c - r, c + r, c + r], fill=AMARILLO)
    # queso
    r2 = r * 0.80
    d.ellipse([c - r2, c - r2, c + r2, c + r2], fill=QUESO)
    # pepperoni
    pr = r * 0.15
    for dx, dy in [(-0.34, -0.30), (0.32, -0.34), (-0.30, 0.32), (0.34, 0.28), (0.02, -0.02)]:
        cx, cy = c + dx * r, c + dy * r
        d.ellipse([cx - pr, cy - pr, cx + pr, cy + pr], fill=ROJO)
        # brillo
        d.ellipse([cx - pr * 0.45, cy - pr * 0.55, cx - pr * 0.05, cy - pr * 0.15],
                  fill=(230, 90, 80, 255))
    # albahaca
    for dx, dy in [(0.52, -0.10), (-0.52, 0.12), (0.10, 0.52)]:
        cx, cy = c + dx * r, c + dy * r
        lr = r * 0.11
        d.ellipse([cx - lr * 1.5, cy - lr * 0.7, cx + lr * 1.5, cy + lr * 0.7], fill=VERDE)
    return img.resize((size, size), Image.LANCZOS)


def main():
    # Web
    icons_dir = APP / "web" / "icons"
    icons_dir.mkdir(parents=True, exist_ok=True)
    icon(192).save(icons_dir / "Icon-192.png")
    icon(512).save(icons_dir / "Icon-512.png")
    icon(192, maskable=True).save(icons_dir / "Icon-maskable-192.png")
    icon(512, maskable=True).save(icons_dir / "Icon-maskable-512.png")
    icon(64).save(APP / "web" / "favicon.png")

    # Android
    res = APP / "android" / "app" / "src" / "main" / "res"
    for name, px in [
        ("mipmap-mdpi", 48), ("mipmap-hdpi", 72), ("mipmap-xhdpi", 96),
        ("mipmap-xxhdpi", 144), ("mipmap-xxxhdpi", 192),
    ]:
        folder = res / name
        if folder.exists():
            icon(px, maskable=True).save(folder / "ic_launcher.png")

    # Windows
    ico_path = APP / "windows" / "runner" / "resources" / "app_icon.ico"
    if ico_path.parent.exists():
        base = icon(256)
        base.save(ico_path, format="ICO",
                  sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])

    print("Iconos generados.")


if __name__ == "__main__":
    main()

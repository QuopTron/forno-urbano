"""Genera los iconos de la app (web, Android y Windows) con la marca Forno Urbano.

Usa el logo de la empresa (app/assets/logo.png): negro sobre blanco.
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "app"
LOGO = APP / "assets" / "logo.png"
BLANCO = (255, 255, 255, 255)


def icon(size: int, maskable: bool = False) -> Image.Image:
    s = 1024
    if maskable:
        img = Image.new("RGBA", (s, s), BLANCO)
    else:
        img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        mask = Image.new("L", (s, s), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, s, s], radius=220, fill=255)
        img.paste(Image.new("RGBA", (s, s), BLANCO), (0, 0), mask)

    logo = Image.open(LOGO).convert("RGBA")
    inner = int(s * (0.68 if maskable else 0.82))
    logo = logo.resize((inner, inner), Image.LANCZOS)
    off = (s - inner) // 2
    img.alpha_composite(logo, (off, off))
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
                  sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64),
                         (128, 128), (256, 256)])

    print("Iconos generados.")


if __name__ == "__main__":
    main()

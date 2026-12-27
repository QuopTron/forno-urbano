"""Prepara los datos de cada pizza para el visor 3D en Three.js.

Para cada foto de pizza calcula el círculo de la pizza (centro y radio en la
foto) y guarda la foto reducida en base64 dentro de un JS que carga el visor:
app/assets/pizzas3d/dato-<id>.js

Uso: python scripts/make-pizzas-3d.py
"""
import base64
import io
import json
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "app", "assets", "pizzas")
OUT = os.path.join(ROOT, "app", "assets", "pizzas3d")

PIZZAS = [
    "atrevida",
    "carnivora",
    "coqueta",
    "criolla",
    "deliciosa",
    "hawaiana",
    "margarita",
]

LADO = 640  # tamaño de la textura de la foto


def find_circle(im):
    """Busca el disco de la pizza en la foto (centro y radios normalizados)."""
    im = im.convert("RGB")
    W, H = im.size
    px = im.load()
    cols = [0] * W
    rows = [0] * H
    step = 2
    for y in range(0, H, step):
        for x in range(0, W, step):
            r, g, b = px[x, y]
            if r > 85 and r - b > 22:
                cols[x] += 1
                rows[y] += 1
    cmin, cmax = _bounds(cols)
    rmin, rmax = _bounds(rows)
    return (
        (cmin + cmax) / 2.0 / W,
        (rmin + rmax) / 2.0 / H,
        (cmax - cmin) / 2.0 / W,
        (rmax - rmin) / 2.0 / H,
    )


def _bounds(counts):
    hi = max(counts) or 1
    thr = max(2, int(hi * 0.06))
    idx = [i for i, c in enumerate(counts) if c >= thr]
    if not idx:
        return 0, len(counts) - 1
    return idx[0], idx[-1]


def main():
    os.makedirs(OUT, exist_ok=True)
    for name in PIZZAS:
        src = os.path.join(SRC, name + ".jpg")
        if not os.path.exists(src):
            print("falta", src)
            continue
        im = Image.open(src)
        uc, vc, sx, sy = find_circle(im)
        chica = im.convert("RGB").resize((LADO, LADO), Image.LANCZOS)
        buf = io.BytesIO()
        chica.save(buf, format="JPEG", quality=88, optimize=True)
        b64 = base64.b64encode(buf.getvalue()).decode("ascii")

        datos = {
            "id": name,
            "uc": round(uc, 4),
            "vc": round(vc, 4),
            "sx": round(sx, 4),
            "sy": round(sy, 4),
            "foto": "data:image/jpeg;base64," + b64,
        }
        js = (
            "window.PIZZA3D_DATOS = window.PIZZA3D_DATOS || {};\n"
            "window.PIZZA3D_DATOS[%s] = %s;\n"
            % (json.dumps(name), json.dumps(datos, separators=(",", ":")))
        )
        dst = os.path.join(OUT, "dato-" + name + ".js")
        with open(dst, "w", encoding="utf-8") as f:
            f.write(js)
        print(
            "%-10s centro=(%.3f, %.3f) radio=(%.3f, %.3f)  %d KB"
            % (name, uc, vc, sx, sy, len(js) // 1024)
        )


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Recorta Aiko Yukishiro por filas/columnas, limpia el fondo blanco y crea SpriteFrames.

No escala, no recolorea y no redibuja los píxeles del personaje. Solo:
  1) elimina el fondo blanco conectado al borde,
  2) recorta cada fotograma con un encuadre común por fila para alinear los pies,
  3) exporta PNG RGBA individuales,
  4) escribe un recurso SpriteFrames de Godot 4 y un manifiesto JSON.
"""
from __future__ import annotations

import json
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets/aiko/source_seq372_0.jpg"
FRAMES_DIR = ROOT / "assets/aiko/frames"
TRES = ROOT / "assets/aiko/aiko_spriteframes.tres"
MANIFEST = ROOT / "assets/aiko/aiko_manifest.json"

COLS, ROWS = 8, 9
# Lienzo común: el personaje nunca se escala; solo se coloca sobre un lienzo
# transparente más grande con el origen en los pies (ANCHOR_X, ANCHOR_Y).
FRAME_W, FRAME_H = 120, 124
ANCHOR_X, ANCHOR_Y = 60, 118

# Mapeo basado en la inspección visual de la hoja. Las filas no usadas por el
# jugador se conservan igualmente como sprites individuales.
ROW_ANIMATIONS = {
    1: ("idle", 6.0, True),
    2: ("walk_alt", 10.0, True),       # variante frontal; no se usa como arriba
    3: ("walk_down", 10.0, True),
    4: ("pick_up", 8.0, False),
    5: ("run", 12.0, True),
    6: ("walk_book", 10.0, True),     # variante frontal con libro
    7: ("idle_alt", 6.0, True),
    8: ("walk_left", 10.0, True),
    9: ("idle_book", 5.0, True),
}

# Animaciones solicitadas y de qué fila sale cada una.
# walk_right reutiliza los fotogramas de perfil izquierdo y el script aplica
# flip_h; no se deforma ni se redibuja el sprite.
REQUESTS = [
    ("idle", 1, False),
    ("walk_down", 3, False),
    ("walk_left", 8, False),
    ("walk_right", 8, True),
    ("run", 5, False),
    ("pick_up", 4, False),
]

MISSING = {
    "walk_up": "La hoja no contiene fotogramas de espaldas. No se inventan.",
    "rest": "La hoja no contiene una pose de descanso (acostada/sentada). No se inventa.",
}


def largest_components(mask: np.ndarray, min_area: int = 24) -> np.ndarray:
    """Conserva componentes conexas con área suficiente y devuelve una máscara."""
    h, w = mask.shape
    seen = np.zeros_like(mask, dtype=bool)
    keep = np.zeros_like(mask, dtype=bool)
    for y in range(h):
        xs = np.flatnonzero(mask[y] & ~seen[y])
        for x in xs:
            if seen[y, x]:
                continue
            q = deque([(int(y), int(x))])
            seen[y, x] = True
            comp = []
            while q:
                cy, cx = q.popleft()
                comp.append((cy, cx))
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        q.append((ny, nx))
            if len(comp) >= min_area:
                for cy, cx in comp:
                    keep[cy, cx] = True
    return keep


def remove_white_background(rgb: np.ndarray) -> np.ndarray:
    """Devuelve alfa 255 para el personaje y 0 para el fondo blanco del borde."""
    a = rgb.astype(np.int16)
    mn = a.min(axis=2)
    mx = a.max(axis=2)
    white = (mn > 232) & ((mx - mn) < 18)
    h, w = white.shape
    bg = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()

    def seed(y: int, x: int) -> None:
        if white[y, x] and not bg[y, x]:
            bg[y, x] = True
            q.append((y, x))

    for x in range(w):
        seed(0, x)
        seed(h - 1, x)
    for y in range(h):
        seed(y, 0)
        seed(y, w - 1)
    while q:
        y, x = q.popleft()
        if y > 0:
            seed(y - 1, x)
        if y + 1 < h:
            seed(y + 1, x)
        if x > 0:
            seed(y, x - 1)
        if x + 1 < w:
            seed(y, x + 1)

    # Limpia el halo blanquecino JPEG en el borde del personaje, sin tocar
    # zonas interiores (como el uniforme o el cabello blancos).
    fg = ~bg
    for _ in range(2):
        near_bg = np.zeros_like(fg)
        near_bg[1:, :] |= bg[:-1, :]
        near_bg[:-1, :] |= bg[1:, :]
        near_bg[:, 1:] |= bg[:, :-1]
        near_bg[:, :-1] |= bg[:, 1:]
        halo = fg & near_bg & (mn > 216) & ((mx - mn) < 22)
        bg |= halo

    fg = ~bg
    fg = largest_components(fg, 24)
    alpha = np.where(fg, 255, 0).astype(np.uint8)
    return alpha


def main() -> None:
    if not SOURCE.exists():
        raise SystemExit(f"No existe la hoja: {SOURCE}")

    image = Image.open(SOURCE).convert("RGB")
    width, height = image.size
    rgb = np.asarray(image)
    alpha = remove_white_background(rgb)
    cw = width // COLS

    FRAMES_DIR.mkdir(parents=True, exist_ok=True)
    for old in FRAMES_DIR.glob("row*.png"):
        old.unlink()

    manifest: dict[str, object] = {
        "source": SOURCE.name,
        "source_size": [width, height],
        "grid": {"columns": COLS, "rows": ROWS},
        "note": "Recorte exacto por cuadrícula, fondo blanco eliminado con flood fill; sin escalar ni redibujar.",
        "rows": {},
        "animations": {},
        "missing": MISSING,
    }

    row_frames: dict[int, dict[int, Image.Image]] = {}
    row_sizes: dict[int, tuple[int, int]] = {}

    for row in range(1, ROWS + 1):
        y0 = round((row - 1) * height / ROWS)
        y1 = round(row * height / ROWS)
        ch = y1 - y0

        # Encuadre local común de la fila (relativo a cada celda de 105 px).
        cells: dict[int, np.ndarray] = {}
        lx0 = ly0 = 10**9
        lx1 = ly1 = -1
        for col in range(1, COLS + 1):
            x0 = (col - 1) * cw
            x1 = col * cw
            mask = alpha[y0:y1, x0:x1] > 0
            mask = largest_components(mask, 24)
            cells[col] = mask
            ys, xs = np.where(mask)
            if len(xs) == 0:
                continue
            lx0 = min(lx0, int(xs.min()))
            lx1 = max(lx1, int(xs.max()) + 1)
            ly0 = min(ly0, int(ys.min()))
            ly1 = max(ly1, int(ys.max()) + 1)
        if lx1 < 0:
            raise RuntimeError(f"Fila {row} vacía")
        pad = 2
        lx0 = max(0, lx0 - pad)
        lx1 = min(cw, lx1 + pad)
        ly0 = max(0, ly0 - pad)
        ly1 = min(ch, ly1 + pad)
        crop_w, crop_h = lx1 - lx0, ly1 - ly0
        if crop_w > FRAME_W or crop_h > FRAME_H - 2:
            raise RuntimeError(f"Fila {row}: el recorte {crop_w}x{crop_h} no cabe en el lienzo")
        pasted_x = ANCHOR_X - crop_w // 2
        pasted_y = ANCHOR_Y - crop_h
        row_sizes[row] = (FRAME_W, FRAME_H)

        anim_name, _speed, _loop = ROW_ANIMATIONS[row]
        row_meta = []
        row_frames[row] = {}
        for col in range(1, COLS + 1):
            x0 = (col - 1) * cw
            x1 = col * cw
            mask = cells[col]
            if not mask.any():
                continue
            cell_rgb = rgb[y0:y1, x0:x1]
            rgba = np.zeros((crop_h, crop_w, 4), dtype=np.uint8)
            rgba[:, :, :3] = cell_rgb[ly0:ly1, lx0:lx1]
            rgba[:, :, 3] = np.where(mask[ly0:ly1, lx0:lx1], 255, 0)
            canvas = Image.new("RGBA", (FRAME_W, FRAME_H), (0, 0, 0, 0))
            canvas.alpha_composite(Image.fromarray(rgba, "RGBA"), (pasted_x, pasted_y))
            out = FRAMES_DIR / f"row{row:02d}_col{col:02d}.png"
            canvas.save(out)
            row_frames[row][col] = canvas
            feet_y = int(np.where(mask)[0].max()) - ly0 + pasted_y
            row_meta.append(
                {
                    "column": col,
                    "file": f"res://assets/aiko/frames/{out.name}",
                    "size": [FRAME_W, FRAME_H],
                    "crop": {"x": lx0, "y": ly0, "w": crop_w, "h": crop_h},
                    "feet_pixel": [ANCHOR_X, feet_y],
                    "feet_anchor": [ANCHOR_X, ANCHOR_Y],
                }
            )
        manifest["rows"][str(row)] = {
            "animation": anim_name,
            "frame_count": len(row_meta),
            "frame_size": [FRAME_W, FRAME_H],
            "feet_anchor": [ANCHOR_X, ANCHOR_Y],
            "frames": row_meta,
        }

    # Construye SpriteFrames.tres
    ext_resources: dict[tuple[str, int], str] = {}
    ext_lines: list[str] = []
    idx = 0
    for row, frames in row_frames.items():
        for col in frames:
            idx += 1
            rid = f"t{idx}_{row}_{col}"
            ext_resources[(row, col)] = rid
            ext_lines.append(
                f'[ext_resource type="Texture2D" path="res://assets/aiko/frames/row{row:02d}_col{col:02d}.png" id="{rid}"]'
            )

    anim_blocks: list[str] = []
    for anim_name, row, flip_h in REQUESTS:
        speed = 12.0 if anim_name == "run" else ROW_ANIMATIONS[row][1]
        loop = anim_name in {"idle", "walk_down", "walk_left", "walk_right", "run"}
        frame_entries = []
        for col in sorted(row_frames[row]):
            rid = ext_resources[(row, col)]
            frame_entries.append(
                '{\n"duration": 1.0,\n"texture": ExtResource("%s")\n}' % rid
            )
        manifest["animations"][anim_name] = {
            "row": row,
            "fps": speed,
            "loop": loop,
            "flip_h": flip_h,
            "frames": [f"res://assets/aiko/frames/row{row:02d}_col{col:02d}.png" for col in sorted(row_frames[row])],
        }
        anim_blocks.append(
            '{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}'
            % (", ".join(frame_entries), "true" if loop else "false", anim_name, speed)
        )

    # idle_book queda disponible como pose extra, no se etiqueta como "rest".
    for anim_name, row, speed in (("idle_book", 9, 5.0),):
        frame_entries = [
            '{\n"duration": 1.0,\n"texture": ExtResource("%s")\n}' % ext_resources[(row, col)]
            for col in sorted(row_frames[row])
        ]
        anim_blocks.append(
            '{\n"frames": [%s],\n"loop": true,\n"name": &"%s",\n"speed": %s\n}'
            % (", ".join(frame_entries), anim_name, speed)
        )
        manifest["animations"][anim_name] = {
            "row": row,
            "fps": speed,
            "loop": True,
            "flip_h": False,
            "frames": [f"res://assets/aiko/frames/row{row:02d}_col{col:02d}.png" for col in sorted(row_frames[row])],
        }

    load_steps = len(ext_lines) + 2
    tres = (
        f'[gd_resource type="SpriteFrames" load_steps={load_steps} format=3]\n\n'
        + "\n".join(ext_lines)
        + "\n\n[resource]\nanimations = ["
        + ", ".join(anim_blocks)
        + "]\n"
    )
    TRES.write_text(tres, encoding="utf-8")
    MANIFEST.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Frames: {sum(len(v) for v in row_frames.values())} en {FRAMES_DIR}")
    print(f"SpriteFrames: {TRES}")
    for name, data in manifest["animations"].items():
        print(f"  {name}: {len(data['frames'])} frames @ {data['fps']} fps flip_h={data['flip_h']}")
    print("Faltantes:", ", ".join(MISSING))


if __name__ == "__main__":
    main()

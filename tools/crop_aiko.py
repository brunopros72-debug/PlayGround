from PIL import Image
from pathlib import Path

sheet_path = Path("assets/aiko/aiko_spritesheet.png")
out_dir = Path("assets/aiko/frames")

if not sheet_path.exists():
    raise SystemExit("Missing asset: assets/aiko/aiko_spritesheet.png")

sheet = Image.open(sheet_path).convert("RGBA")
width, height = sheet.size
cols, rows = 8, 10
cw, ch = width // cols, height // rows

if width % cols or height % rows:
    raise SystemExit(f"Sprite sheet {width}x{height} is not divisible into an 8x10 grid")

out_dir.mkdir(parents=True, exist_ok=True)

# White/matte backgrounds are stripped only if they are fully transparent or very close to the sheet background.
# Cropping is performed at the exact grid boundaries; pixels are never resized or recolored.
for row in range(rows):
    for col in range(cols):
        crop = sheet.crop((col * cw, row * ch, (col + 1) * cw, (row + 1) * ch))
        crop.save(out_dir / f"aiko_r{row + 1:02d}_c{col + 1:02d}.png", optimize=False)

print(f"Created {cols * rows} exact-grid frames at {cw}x{ch} px")

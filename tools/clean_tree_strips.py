from PIL import Image
from pathlib import Path
project_dir = Path(__file__).resolve().parents[1]
source_dir = project_dir / 'assets' / 'environment' / 'propuestas' / 'arboles_brisa' / 'fuentes'
output_dir = project_dir / 'assets' / 'environment' / 'trees' / 'temporary'
if not source_dir.is_dir():
    raise SystemExit(f'No se encontró la carpeta de imágenes fuente: {source_dir}')
output_dir.mkdir(parents=True, exist_ok=True)
for source in sorted(source_dir.glob('arbol*.png')):
    image = Image.open(source).convert('RGBA')
    pixels = image.load()
    width, height = image.size
    corners = [pixels[0, 0][:3], pixels[width - 1, 0][:3], pixels[0, height - 1][:3], pixels[width - 1, height - 1][:3]]
    background = tuple(sorted(c[i] for c in corners)[len(corners) // 2] for i in range(3))
    removed = 0
    for y in range(height):
        for x in range(width):
            red, green, blue, alpha = pixels[x, y]
            neutral = max(red, green, blue) - min(red, green, blue) <= 20
            near_background = max(abs(red - background[0]), abs(green - background[1]), abs(blue - background[2])) <= 55
            if neutral and near_background:
                pixels[x, y] = (0, 0, 0, 0)
                removed += 1
    image.save(output_dir / source.name, optimize=True)
    print(f'{source.name}: eliminados {removed} píxeles del fondo y su halo, incluyendo huecos aislados')

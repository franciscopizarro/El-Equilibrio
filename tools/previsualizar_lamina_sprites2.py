from collections import deque
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets/referencias/sprites_2_lamina.jpg"
OUTPUT = ROOT / "assets/referencias/sprites2_previsualizacion.png"


def is_checker(pixel):
    """Reconoce los tonos neutros del damero que simula transparencia en el JPG."""
    red, green, blue, _ = pixel
    return min(red, green, blue) > 145 and max(red, green, blue) - min(red, green, blue) < 55


def cutout(image, bounds):
    """Recorta una celda y vuelve transparente el damero conectado a sus bordes."""
    result = image.crop(bounds).convert("RGBA")
    width, height = result.size
    pixels = result.load()
    visited = bytearray(width * height)
    queue = deque()

    def seed(x, y):
        index = y * width + x
        if not visited[index] and is_checker(pixels[x, y]):
            visited[index] = 1
            queue.append((x, y))

    for x in range(width):
        seed(x, 0)
        seed(x, height - 1)
    for y in range(height):
        seed(0, y)
        seed(width - 1, y)

    while queue:
        x, y = queue.popleft()
        pixels[x, y] = (0, 0, 0, 0)
        if x:
            seed(x - 1, y)
        if x + 1 < width:
            seed(x + 1, y)
        if y:
            seed(x, y - 1)
        if y + 1 < height:
            seed(x, y + 1)

    bounds = result.getbbox()
    return result.crop(bounds) if bounds else result


def make_strip(source, x0, x1, y0, y1, count, width=58, height=94):
    """Distribuye una secuencia en celdas y la escala para comparar su tamaño en juego."""
    strip = Image.new("RGBA", (count * width, height), (0, 0, 0, 0))
    step = (x1 - x0) / count
    for index in range(count):
        left = round(x0 + index * step)
        right = round(x0 + (index + 1) * step)
        sprite = cutout(source, (left, y0, right, y1))
        box = sprite.getbbox()
        if not box:
            continue
        sprite = sprite.crop(box)
        sprite.thumbnail((width - 8, height - 4), Image.Resampling.LANCZOS)
        strip.alpha_composite(sprite, ((index * width + width - sprite.width) // 2, height - sprite.height - 2))
    return strip


def main():
    source = Image.open(SOURCE).convert("RGBA")
    canvas = Image.new("RGB", (1540, 1030), "#10231f")
    draw = ImageDraw.Draw(canvas)
    title_font = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 25)
    section_font = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 19)
    small_font = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 12)
    columns = [18, 528, 1038]
    column_titles = ["JUGADOR", "GUARDIANA", "CORRUPCIÓN"]

    for x, title in zip(columns, column_titles):
        draw.rounded_rectangle((x, 14, x + 480, 52), radius=8, fill="#214840", outline="#83b58b", width=2)
        draw.text((x + 14, 20), title, font=title_font, fill="#f4e6bf")

    groups = [
        (0, "Caminar", 10, 365, 48, 109, 8),
        (0, "Salto", 10, 280, 137, 193, 7),
        (0, "Ataque con espada", 8, 462, 221, 278, 9),
        (0, "Lanzamiento mágico", 8, 500, 294, 348, 9),
        (1, "Reposo", 530, 758, 49, 106, 5),
        (1, "Caminar", 526, 828, 128, 185, 7),
        (1, "Diálogo", 526, 926, 207, 264, 8),
        (1, "Gesto", 526, 815, 292, 348, 5),
        (2, "Transformación natural → corrupta", 10, 500, 400, 481, 8),
        (2, "Enemigo corrompido · reposo", 525, 961, 409, 480, 7),
        (2, "Ataque corrompido", 525, 1010, 510, 567, 8),
        (2, "Reacción / derrota", 525, 1013, 620, 670, 8),
    ]
    row_heights = [66, 66, 70, 58]
    used_rows = [0, 0, 0]
    for column, label, x0, x1, y0, y1, count in groups:
        row = used_rows[column]
        y = 68 + row * 232
        draw.text((columns[column] + 4, y), label, font=section_font, fill="#d7e2d3")
        draw.rounded_rectangle((columns[column], y + 27, columns[column] + 480, y + 164), radius=7, fill="#1b302d", outline="#49645a", width=1)
        strip = make_strip(source, x0, x1, y0, y1, count)
        strip_width = min(strip.width, 470)
        if strip.width > strip_width:
            strip = strip.crop((0, 0, strip_width, strip.height))
        canvas.paste(strip, (columns[column] + 6, y + 45), strip)
        draw.text((columns[column] + 5, y + 170), f"{count} poses · recorte de la categoría etiquetada", font=small_font, fill="#a9b9a8")
        used_rows[column] += 1

    canvas.save(OUTPUT)
    print(OUTPUT)


if __name__ == "__main__":
    main()

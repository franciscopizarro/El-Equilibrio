from collections import deque
from pathlib import Path

from PIL import Image, ImageOps


ROOT = Path(__file__).resolve().parents[1]
SOURCES = {
    "player": ROOT / "assets/referencias/player_lamina.png",
    "guardian": ROOT / "assets/referencias/guardiana_lamina.png",
}


def is_paper(pixel):
    """Detecta el papel claro de la lámina sin borrar los colores del personaje."""
    red, green, blue, _ = pixel
    return (
        red > 145
        and green > 135
        and blue > 120
        and red >= green - 8
        and green >= blue - 12
        and red - blue < 100
    )


def remove_connected_paper(image):
    """Vuelve transparente solo el papel conectado a los bordes del recorte."""
    rgba = image.convert("RGBA")
    pixels = rgba.load()
    width, height = rgba.size
    visited = bytearray(width * height)
    queue = deque()

    def add_if_paper(x, y):
        index = y * width + x
        if not visited[index] and is_paper(pixels[x, y]):
            visited[index] = 1
            queue.append((x, y))

    for x in range(width):
        add_if_paper(x, 0)
        add_if_paper(x, height - 1)
    for y in range(height):
        add_if_paper(0, y)
        add_if_paper(width - 1, y)

    while queue:
        x, y = queue.popleft()
        pixels[x, y] = (0, 0, 0, 0)
        if x:
            add_if_paper(x - 1, y)
        if x + 1 < width:
            add_if_paper(x + 1, y)
        if y:
            add_if_paper(x, y - 1)
        if y + 1 < height:
            add_if_paper(x, y + 1)

    return rgba


def save_frame(source, rect, destination, canvas=(192, 256), max_art=(162, 232)):
    """Recorta una pose, limpia el fondo y la centra en un lienzo uniforme."""
    crop = source.crop(rect)
    transparent = remove_connected_paper(crop)
    bounds = transparent.getbbox()
    if bounds is None:
        raise ValueError(f"No se detectó el personaje en {destination}")
    art = transparent.crop(bounds)
    # Amplía las poses pequeñas de la lámina a un tamaño legible en pantalla.
    factor = min(max_art[0] / art.width, max_art[1] / art.height)
    art = art.resize((round(art.width * factor), round(art.height * factor)), Image.Resampling.LANCZOS)
    output = Image.new("RGBA", canvas, (0, 0, 0, 0))
    x = (canvas[0] - art.width) // 2
    y = canvas[1] - art.height - 8
    output.alpha_composite(art, (x, y))
    output.save(destination)


def main():
    player = Image.open(SOURCES["player"]).convert("RGBA")
    guardian = Image.open(SOURCES["guardian"]).convert("RGBA")
    player_dir = ROOT / "assets/personaje/player_activo"
    idle_dir = player_dir / "idle"
    run_dir = player_dir / "run"
    jump_dir = player_dir / "jump"
    attack_dir = player_dir / "attack"
    guardian_dir = ROOT / "assets/personaje/guardiana_activa"
    idle_dir.mkdir(parents=True, exist_ok=True)
    run_dir.mkdir(parents=True, exist_ok=True)
    jump_dir.mkdir(parents=True, exist_ok=True)
    attack_dir.mkdir(parents=True, exist_ok=True)
    guardian_dir.mkdir(parents=True, exist_ok=True)

    # El retrato lateral mantiene una pose de reposo coherente con el ciclo de carrera.
    save_frame(player, (230, 130, 345, 455), idle_dir / "idle_00.png")

    # Ciclo de caminar del protagonista: ocho celdas uniformes en la lámina.
    for index in range(8):
        x = 25 + index * 55
        save_frame(player, (x, 566, x + 55, 668), run_dir / f"run_{index:02d}.png")

    # Ciclo de salto del protagonista, guardado aparte para activarlo en Godot.
    for index in range(8):
        x = 25 + index * 55
        save_frame(player, (x, 704, x + 55, 786), jump_dir / f"jump_{index:02d}.png")

    # Seis celdas del ataque de espada/cuerpo a cuerpo, sin títulos ni numeración.
    attack_cells = [(20, 96), (96, 171), (171, 245), (245, 319), (319, 395), (395, 490)]
    for index, (left, right) in enumerate(attack_cells):
        save_frame(player, (left, 817, right, 884), attack_dir / f"attack_{index:02d}.png")

    # Pose completa de la Guardiana tomada de la ilustración principal de su lámina.
    save_frame(guardian, (10, 95, 220, 521), guardian_dir / "guardiana.png", (240, 480), (224, 464))

    print("Fotogramas extraídos en:", player_dir)
    print("Ilustración de la Guardiana extraída en:", guardian_dir)


if __name__ == "__main__":
    main()

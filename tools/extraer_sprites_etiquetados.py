from collections import deque  # Importa la cola usada para quitar el fondo conectado.
from pathlib import Path  # Importa rutas portables para leer y escribir recursos.
from PIL import Image  # Importa las operaciones de recorte, transparencia y escalado.

ROOT = Path(__file__).resolve().parents[1]  # Calcula la carpeta raíz del proyecto Godot.
SOURCE = ROOT / "assets/referencias/sprites_2_lamina.jpg"  # Conserva la hoja etiquetada como fuente.
OUTPUT = ROOT / "assets/personaje/sprites2"  # Agrupa los fotogramas extraídos de esta hoja.
FRAME_SIZE = (128, 128)  # Usa lienzos iguales para mantener una escala y un punto de apoyo coherentes.


def is_checker(pixel):  # Decide si un píxel parece uno de los grises neutros del damero.
    red, green, blue, _ = pixel  # Separa los canales de color del píxel.
    return min(red, green, blue) > 145 and max(red, green, blue) - min(red, green, blue) < 55  # Selecciona grises claros poco saturados.


def remove_connected_checker(image):  # Elimina solo el damero que llega al borde del recorte.
    pixels = image.load()  # Obtiene acceso directo a los píxeles del recorte RGBA.
    width, height = image.size  # Guarda las dimensiones del recorte.
    visited = bytearray(width * height)  # Evita visitar dos veces un mismo píxel.
    queue = deque()  # Crea la cola de píxeles pendientes.

    def add_if_background(x, y):  # Añade a la cola un píxel de damero todavía no visitado.
        index = y * width + x  # Calcula el índice lineal del píxel.
        if not visited[index] and is_checker(pixels[x, y]):  # Comprueba si es un píxel neutro conectado al fondo.
            visited[index] = 1  # Marca el píxel antes de encolarlo.
            queue.append((x, y))  # Añade la coordenada para procesarla.

    for x in range(width):  # Recorre los bordes horizontales del recorte.
        add_if_background(x, 0)  # Añade el posible fondo en el borde superior.
        add_if_background(x, height - 1)  # Añade el posible fondo en el borde inferior.
    for y in range(height):  # Recorre los bordes verticales del recorte.
        add_if_background(0, y)  # Añade el posible fondo en el borde izquierdo.
        add_if_background(width - 1, y)  # Añade el posible fondo en el borde derecho.
    while queue:  # Procesa el fondo contiguo hasta vaciar la cola.
        x, y = queue.popleft()  # Obtiene la siguiente coordenada que se debe limpiar.
        pixels[x, y] = (0, 0, 0, 0)  # Vuelve transparente el píxel de damero.
        for neighbor_x, neighbor_y in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1), (x - 1, y - 1), (x + 1, y - 1), (x - 1, y + 1), (x + 1, y + 1)):  # Sigue el damero incluso cuando solo conecta en diagonal.
            if 0 <= neighbor_x < width and 0 <= neighbor_y < height:  # Comprueba que la coordenada vecina siga dentro del recorte.
                add_if_background(neighbor_x, neighbor_y)  # Visita el vecino para mantener el borde del sprite limpio.
    return image  # Devuelve el recorte con transparencia real.


def extract_frame(sheet, bounds):  # Extrae una pose y la alinea en un lienzo común.
    frame = remove_connected_checker(sheet.crop(bounds).convert("RGBA"))  # Recorta y elimina el fondo conectado.
    alpha_bounds = frame.getchannel("A").getbbox()  # Encuentra la silueta visible sin contar el fondo transparente.
    canvas = Image.new("RGBA", FRAME_SIZE, (0, 0, 0, 0))  # Crea el fotograma transparente de dimensiones fijas.
    if alpha_bounds:  # Comprueba que haya una silueta visible en el recorte.
        frame = frame.crop(alpha_bounds)  # Ajusta el recorte a los píxeles opacos.
        scale = min(104 / frame.width, 112 / frame.height)  # Calcula un factor común para ampliar sin deformar la pose.
        frame = frame.resize((max(1, round(frame.width * scale)), max(1, round(frame.height * scale))), Image.Resampling.LANCZOS)  # Amplía la pose hasta ocupar el fotograma sin estirarla.
        destination = ((FRAME_SIZE[0] - frame.width) // 2, FRAME_SIZE[1] - frame.height - 5)  # Centra la pose y alinea sus pies.
        canvas.alpha_composite(frame, destination)  # Pega la pose sobre el lienzo común con alfa.
    return canvas  # Devuelve el fotograma listo para Godot.


def save_sequence(sheet, name, x0, x1, y0, y1, count):  # Guarda todos los fotogramas de una fila etiquetada.
    folder = OUTPUT / name  # Define la carpeta propia de la animación.
    folder.mkdir(parents=True, exist_ok=True)  # Crea la carpeta si todavía no existe.
    step = (x1 - x0) / count  # Calcula el ancho de cada celda según la cantidad rotulada.
    for index in range(count):  # Recorre las celdas de izquierda a derecha.
        left = round(x0 + index * step)  # Calcula el borde izquierdo de la celda actual.
        right = round(x0 + (index + 1) * step)  # Calcula el borde derecho de la celda actual.
        frame = extract_frame(sheet, (left, y0, right, y1))  # Extrae, limpia y alinea esta pose.
        frame.save(folder / f"{name}_{index:02d}.png")  # Escribe un PNG transparente para Godot.


def main():  # Extrae los fotogramas de las categorías identificadas en la lámina.
    sheet = Image.open(SOURCE).convert("RGBA")  # Carga la hoja JPG conservada como referencia.
    sequences = [  # Relaciona los nombres de animación con las zonas rotuladas de la lámina.
        ("player_idle", 10, 54, 48, 109, 1),  # Jugador: pose inicial reutilizada como reposo.
        ("player_run", 10, 365, 48, 109, 8),  # Jugador: ocho poses de caminar.
        ("player_jump", 10, 280, 137, 193, 7),  # Jugador: siete poses de salto.
        ("player_sword", 8, 462, 221, 278, 9),  # Jugador: nueve poses de ataque con espada.
        ("player_magic", 8, 500, 294, 348, 9),  # Jugador: nueve poses de lanzamiento mágico.
        ("guardian_idle", 530, 758, 49, 106, 5),  # Guardiana: cinco poses de reposo.
        ("guardian_walk", 526, 828, 128, 185, 7),  # Guardiana: siete poses de caminar.
        ("guardian_dialogue", 526, 926, 207, 264, 8),  # Guardiana: ocho poses de diálogo.
        ("guardian_gesture", 526, 815, 292, 348, 5),  # Guardiana: cinco poses de gesto.
        ("guardian_transform", 10, 500, 400, 481, 8),  # Guardiana: ocho etapas de transformación.
        ("corrupt_idle", 525, 961, 409, 480, 7),  # Enemigo: siete poses de reposo corrompido.
        ("corrupt_attack", 525, 1010, 510, 567, 8),  # Enemigo: ocho poses de ataque corrompido.
        ("corrupt_hit", 525, 1013, 620, 670, 8),  # Enemigo: ocho poses de reacción y derrota.
    ]  # Cierra la lista de secuencias y sus áreas de origen.
    for name, x0, x1, y0, y1, count in sequences:  # Recorre las animaciones etiquetadas.
        save_sequence(sheet, name, x0, x1, y0, y1, count)  # Exporta los fotogramas de la secuencia actual.
    print(f"Fotogramas extraídos en {OUTPUT}")  # Informa la carpeta de salida.


if __name__ == "__main__":  # Ejecuta la extracción solo al iniciar este archivo directamente.
    main()  # Genera los recursos PNG usados por el proyecto.

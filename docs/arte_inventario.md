# Arte del inventario

Integrado en scenes/ui/inventory_screen.tscn. Los PNG originales se conservan; las texturas *_recortado.tres seleccionan regiones sin modificar los archivos.

- MarcoExterior: panel 1144 × 652.
- Equipo_01_Marco a Equipo_08_Marco: 78 × 78.
- Objeto_01/Marco a Objeto_24/Marco: 68 × 68.
- FichaNahui: marco del personaje, ajustado al área existente de 284 × 360; VistaNahui conserva sus 244 × 270.
- Cerrar: TextureButton de 42 × 42; conserva close_requested. Se usa BaseButton para conectar la señal.

Los nombres, cantidades, retrato, estadísticas, botones transparentes de acciones y arrastre permanecen dinámicos. El panel interior liso evita que las divisiones pintadas de la imagen interfieran con la distribución real. No se necesitan imágenes adicionales para esta versión.

Verificación: tools/preview_inventory_art.gd comprueba las 24 casillas, los ocho espacios de equipo, la vinculación al jugador y la señal de cierre. Sin --headless guarda build/inventario_integrado.png para revisión visual. Las pruebas usan APPDATA dentro de build/shop_test_data para mantener separados los guardados de prueba.

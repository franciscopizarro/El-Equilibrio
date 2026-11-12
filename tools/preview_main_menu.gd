extends SceneTree
func _initialize():
 call_deferred("run_preview")
func run_preview():
 root.size = Vector2i(1280, 720)
 var menu = load("res://scenes/menu.tscn").instantiate()
 root.add_child(menu)
 assert(menu.main_panel.visible)
 menu._show_options()
 assert(menu.options_panel.visible and not menu.main_panel.visible)
 menu._hide_options()
 menu._show_credits()
 assert(menu.credits_panel.visible)
 menu._hide_credits()
 menu._show_touch_controls()
 assert(menu.touch_controls_panel.visible)
 menu._hide_touch_controls()
 for frame in range(5):
  await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://build/inicio_redisenado.png")
 print("MENU_OK: inicio, opciones, créditos y controles")
 quit()

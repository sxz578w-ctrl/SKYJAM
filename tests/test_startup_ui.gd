extends SceneTree

func _initialize() -> void:
	call_deferred("_run_startup_test")

func _run_startup_test() -> void:
	var packed_scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	assert(packed_scene != null, "Main scene must load.")
	var game: Node = packed_scene.instantiate()
	root.add_child(game)

	await create_timer(2.2).timeout

	var menu: Control = game.find_child("SKYJAMMenuUI", true, false) as Control
	assert(menu != null, "Main menu UI must exist.")
	assert(menu.visible, "Main menu UI must be visible after loading.")
	var main_menu: Control = menu.find_child("MainMenu", true, false) as Control
	assert(main_menu != null and main_menu.visible, "Main menu screen must be shown after loading.")

	var camera: Camera3D = game.get_viewport().get_camera_3d()
	assert(camera != null, "A current 3D camera must be active.")

	var app_icon: Texture2D = load("res://assets/skyjam_icon.svg") as Texture2D
	assert(app_icon != null, "Custom application icon must load.")
	var menu_background: Texture2D = load("res://assets/skyjam_menu.svg") as Texture2D
	assert(menu_background != null, "Menu background must load.")

	print("SKYJAM startup UI test: loading, menu, camera, icon, and background passed.")
	game.queue_free()
	quit(0)

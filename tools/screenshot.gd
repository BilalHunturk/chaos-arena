extends SceneTree
## Kullanım (pencere açar, başsız çalışmaz):
##   godot --path . -s res://tools/screenshot.gd -- <sahne.tscn> <çıktı.png> [kare=60]
## Sahneyi kurar, N kare bekler, görüntüyü PNG olarak kaydeder ve çıkar.

const DEFAULT_FRAMES := 60


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("Kullanım: -- <sahne.tscn> <çıktı.png> [kare]")
		quit(2)
		return
	var frames := int(args[2]) if args.size() > 2 else DEFAULT_FRAMES
	var packed := load(args[0]) as PackedScene
	if packed == null:
		push_error("Sahne yüklenemedi: %s" % args[0])
		quit(2)
		return
	root.add_child(packed.instantiate())
	for i in maxi(frames, 1):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(args[1])
	if err != OK:
		push_error("PNG kaydedilemedi (%d): %s" % [err, args[1]])
		quit(1)
		return
	print("Kaydedildi: %s (%dx%d)" % [args[1], img.get_width(), img.get_height()])
	quit(0)

extends SceneTree
## Kullanım: godot --headless --path . -s res://tests/run_tests.gd
## İsteğe bağlı filtre: ... -s res://tests/run_tests.gd -- test_map
## res://tests/ altındaki test_*.gd dosyalarını bulur ve test_ metotlarını çalıştırır.

const TEST_DIR := "res://tests/"


func _initialize() -> void:
	var filter := ""
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		filter = args[0]

	var files: Array[String] = []
	for f in DirAccess.get_files_at(TEST_DIR):
		if f.begins_with("test_") and f.ends_with(".gd") and f != "test_case.gd":
			if filter == "" or f.contains(filter):
				files.append(f)
	files.sort()

	var passed := 0
	var failed := 0
	for f in files:
		var script: GDScript = load(TEST_DIR + f)
		if script == null or not script.can_instantiate():
			print("HATA  %s: betik yüklenemedi" % f)
			failed += 1
			continue
		var names: Array[String] = []
		for m in script.get_script_method_list():
			var n: String = m["name"]
			if n.begins_with("test_") and not names.has(n):
				names.append(n)
		for n in names:
			var t: TestCase = script.new()
			t.call(n)
			if t.failures.is_empty():
				passed += 1
			else:
				failed += 1
				print("FAIL  %s::%s" % [f, n])
				for msg in t.failures:
					print("      " + msg)

	print("\n%d geçti, %d başarısız (%d dosya)" % [passed, failed, files.size()])
	quit(1 if failed > 0 or passed == 0 else 0)

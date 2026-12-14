extends SceneTree

func _initialize() -> void:
	var output = ProjectSettings.globalize_path("res://../builds/release/lingban-harbor")
	if OS.has_environment("LINGBAN_PACK"):
		output = OS.get_environment("LINGBAN_PACK")
	if "--staging" in OS.get_cmdline_user_args():
		output = ProjectSettings.globalize_path("res://qa/staging-echo")
	if FileAccess.file_exists(output.path_join("Lingban.pck")):
		push_error("Package already exists. Choose a clean build directory.")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("Could not create package directory.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa"))
	var binary_settings = ProjectSettings.globalize_path("res://qa/project.binary")
	var error = ProjectSettings.save_custom(binary_settings)
	if error != OK:
		push_error("Could not prepare project settings")
		quit(1)
		return
	var packer = PCKPacker.new()
	error = packer.pck_start(output.path_join("Lingban.pck"))
	if error == OK:
		error = packer.add_file("project.binary", binary_settings)
	var props=Image.new()
	if props.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/sprites.png"))!=OK:
		quit(1)
		return
	props.fill_rect(Rect2i(0,0,1024,256),Color.TRANSPARENT)
	var stripped=ProjectSettings.globalize_path("res://qa/island_props.png")
	if error==OK: error=props.save_png(stripped)
	if error==OK: error=packer.add_file("art/sprites.png",stripped)
	if error==OK: error=packer.add_file("main.gd",ProjectSettings.globalize_path("res://island_host.gd"))
	for filename in ["desktop_care.gd","harbor.gd","harbor_view.gd","art/pier.png","art/people.png","tide.gd","ferry.gd","art/tide.png","island.gd", "duet.gd", "art/mint.png", "art/atlas.png", "art/gifts.png", "main.tscn", "state.gd", "garden.gd",
			"echo.gd", "chimes.gd", "island_props.gd", "square.gd", "art/home.png", "art/garden.png","art/square.webp"]:
		if FileAccess.get_file_as_bytes("res://"+filename).is_empty():
			push_error("Missing package input: "+filename)
			quit(1)
			return
		if error == OK:
			error = packer.add_file(filename, ProjectSettings.globalize_path("res://" + filename))
	if error == OK:
		error = packer.flush()
	var notices = FileAccess.open(output.path_join("GODOT-LICENSES.txt"), FileAccess.WRITE)
	if notices != null:
		notices.store_string(Engine.get_license_text() + "\n\nThird-party components\n")
		for component in Engine.get_copyright_info():
			notices.store_string(JSON.stringify(component) + "\n")
		var licenses = Engine.get_license_info()
		for title in licenses:
			notices.store_string("\n" + str(title) + "\n" + str(licenses[title]) + "\n")
		notices.close()
	else:
		push_error("Missing engine notices")
		quit(1)
		return
	if FileAccess.get_file_as_bytes(output.path_join("GODOT-LICENSES.txt")).size()<2000:
		quit(1)
		return
	print("PACKAGE RESULT ", error)
	quit(0 if error == OK else 1)

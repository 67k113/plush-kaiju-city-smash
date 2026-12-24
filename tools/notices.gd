extends SceneTree

func _initialize():
	var file = FileAccess.open("res://build/windows-v3/Godot-Licenses.txt",FileAccess.WRITE)
	file.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		file.store_line("\n"+component.name)
		for part in component.parts:
			file.store_line("\n".join(part.copyright))
			file.store_line(part.license)
	var licenses = Engine.get_license_info()
	for id in licenses:
		file.store_line("\n"+id+"\n"+licenses[id])
	file.close()
	quit()

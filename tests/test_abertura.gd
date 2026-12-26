extends RefCounted
# A abertura é nossa, e o aviso que a licença do Godot pede vai junto do jogo.

func test_a_abertura_tem_o_logo() -> bool:
	var imagem: String = ProjectSettings.get_setting("application/boot_splash/image")
	return imagem == "res://assets/capa/abertura.png" and FileAccess.file_exists(imagem)

func test_a_licenca_do_motor_vai_junto() -> bool:
	var f := ConfigFile.new()
	return f.load("res://export_presets.cfg") == OK and "CREDITOS.md" in f.get_value("preset.0", "include_filter") and Engine.get_license_text().strip_edges() in FileAccess.get_file_as_string("res://CREDITOS.md")

func test_o_menu_nasce_da_cor_da_abertura_uma_vez_so() -> bool:
	Capa._abriu = false
	var viu := []
	for k in 2:
		var menu: Menu = load("res://scenes/menu.tscn").instantiate()
		Engine.get_main_loop().root.add_child(menu)
		var veus := menu.get_children().filter(func(n: Node) -> bool: return n is ColorRect and n.visible and n.color == ProjectSettings.get_setting("application/boot_splash/bg_color"))
		viu.append(veus.size())
		if k == 0:
			viu.append(veus.all(func(v: ColorRect) -> bool: return v.get_index() == menu.get_child_count() - 1 and v.mouse_filter == Control.MOUSE_FILTER_IGNORE))
		menu.free()
	return viu == [1, true, 0]

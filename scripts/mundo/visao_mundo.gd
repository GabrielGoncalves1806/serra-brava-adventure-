extends Node3D

var chunk_inst: MeshInstance3D = null
var menu_mundo: Control = null

func _ready() -> void:
	var jogo: Node = get_node("/root/Jogo")
	var salv_var: Variant = jogo.get("semente")
	if salv_var != null and int(salv_var) > 0:
		montar(int(salv_var))
	else:
		mostrar_menu()

func mostrar_menu() -> void:
	var menu: Control = MenuMundo.new()
	menu.set_as_top_level(true)
	add_child(menu)
	menu.grab_focus()

func montar(semente: int = 12345) -> void:
	var jogo = get_node_or_null("/root/Jogo")
	if jogo != null:
		jogo.semente = semente
	var mundo := Mundo.new()
	add_child(mundo)
	var blocos := Gerador.gerar(semente)
	for x in range(16):
		for z in range(16):
			for y in range(64):
				var id: int = blocos[x + z * 128 + y * 128 * 128]
				if id != 0:
					mundo.definir_bloco(Vector3i(x, y, z), id)
	var mesh := MalhaChunk.construir(mundo, Vector3i(0, 0, 0))
	if mesh == null:
		print("Nenhum bloco para gerar malha")
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	chunk_inst = mi
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	print("Mundo gerado com semente: " + str(semente))

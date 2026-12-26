extends Node
# Fotografa o modelo 3D de cada item e grava assets/icones/<id>.png, com fundo transparente.
# Precisa de janela: godot --path . res://tools/icones.tscn   (depois: godot --headless --path . --import)

const LADO := 128
const FINO := 4  # fotografa maior e encolhe, pra borda sair lisa
const DE_LADO := Vector3(0.75, 0.62, 1.0)  # de onde a câmera olha
const FERRAMENTA := Vector3(0.25, 0.12, 1.0)
const ENXADA := Vector3(1.0, 0.2, 0.9)  # de frente, a pá dela fica de quina

var _tela := SubViewport.new()
var _camera := Camera3D.new()
var _item := MeshInstance3D.new()

func _ready() -> void:
	_montar()
	for id: String in Dados.itens.keys() + ["ui_vida", "ui_folego", "ui_calor"]:
		var ferramenta: bool = Dados.item(StringName(id)).get("tool", "shield") not in ["shield", "armor"] or Dados.item(StringName(id)).has("flecha")  # escudo e armadura não vão deitados
		var de := FERRAMENTA if ferramenta or id.begins_with("ui_") else DE_LADO
		await _gravar(id, Modelos.item(StringName(id)), ENXADA if id == "enxada" else de, -PI / 4.0 if ferramenta else 0.0)
	print("Ícones gravados")
	get_tree().quit()

func _montar() -> void:
	var tela := _tela
	tela.size = Vector2i.ONE * LADO * FINO
	tela.transparent_bg = true
	tela.own_world_3d = true
	tela.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(tela)
	var ambiente := WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.environment.ambient_light_color = Color("#d5e2f0")
	ambiente.environment.ambient_light_energy = 0.75
	tela.add_child(ambiente)
	var sol := DirectionalLight3D.new()
	sol.light_color = Color("#fff3dc")
	sol.light_energy = 1.15
	tela.add_child(sol)
	sol.look_at_from_position(Vector3(-0.7, 1.5, 1.0), Vector3.ZERO)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	tela.add_child(_camera)
	tela.add_child(_item)

func _gravar(id: String, malha: Mesh, de: Vector3, rolar := 0.0) -> void:
	_item.mesh = malha
	_enquadrar(_camera, malha, de, rolar)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var foto := _tela.get_texture().get_image()
	foto.resize(LADO, LADO, Image.INTERPOLATE_LANCZOS)
	foto.save_png("res://assets/icones/%s.png" % id)

# Gira a câmera e acha a menor moldura quadrada em que o modelo inteiro cabe.
func _enquadrar(camera: Camera3D, malha: Mesh, de: Vector3, rolar: float) -> void:
	camera.basis = Basis.looking_at(-de.normalized(), Vector3.UP).rotated(de.normalized(), -rolar)
	var ver := camera.basis.inverse()
	var moldura := AABB(ver * malha.get_faces()[0], Vector3.ZERO)
	for v: Vector3 in malha.get_faces():
		moldura = moldura.expand(ver * v)
	camera.position = camera.basis * (moldura.get_center() + Vector3(0, 0, moldura.size.z / 2.0 + 1.0))
	camera.size = maxf(moldura.size.x, moldura.size.y) * 1.06
	camera.near = 0.05
	camera.far = moldura.size.z + 3.0

extends PanelContainer
class_name Retrato
# O boneco do jogador na mochila, com o que está na mão. Vira pro lado do mouse.

const PROPORCAO := 220.0 / 300.0  # mais estreito que isto, a câmera segura a largura: senão corta o escudo
const LENTE := 34.0

var _boneco := Boneco.new()
var _tela := SubViewport.new()
var _defesa := Label.new()  # quanto a armadura segura, embaixo dele

const NO_ALTO := Vector3(0, 90, 0)  # longe do mapa da luz, que apagaria quem está "embaixo da terra"

func _init() -> void:
	add_theme_stylebox_override("panel", Estilo.slot("normal"))
	var moldura := SubViewportContainer.new()
	moldura.stretch = true  # do tamanho que sobrar pra ele
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(moldura)
	_tela.transparent_bg = true
	_tela.own_world_3d = true
	_tela.msaa_3d = Viewport.MSAA_4X
	_tela.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	moldura.add_child(_tela)
	var ambiente := WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.environment.ambient_light_color = Color("#e9dcc8")
	ambiente.environment.ambient_light_energy = 0.7
	_tela.add_child(ambiente)
	var sol := DirectionalLight3D.new()
	sol.light_color = Color("#fff0d8")
	sol.light_energy = 1.1
	sol.rotation = Vector3(-0.7, 0.6, 0)
	_tela.add_child(sol)
	var camera := Camera3D.new()
	camera.position = NO_ALTO + Vector3(-0.24, 1.04, 4.4)  # o boneco um pouco pra direita: sobra lugar pra ferramenta
	_tela.add_child(camera)
	_enquadrar(camera)
	_tela.size_changed.connect(_enquadrar.bind(camera))
	_boneco.montar()
	_boneco.position = NO_ALTO
	_tela.add_child(_boneco)
	_defesa.size_flags_vertical = Control.SIZE_SHRINK_END
	_defesa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_defesa.add_theme_font_size_override("font_size", Tamanhos.letra(15))
	_defesa.add_theme_color_override("font_color", Estilo.OURO)
	_defesa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_defesa)
	dizer(0.0)

func _enquadrar(camera: Camera3D) -> void:
	var estreito := float(_tela.size.x) / maxf(1.0, _tela.size.y) < PROPORCAO
	camera.keep_aspect = Camera3D.KEEP_WIDTH if estreito else Camera3D.KEEP_HEIGHT
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(LENTE / 2.0)) * PROPORCAO)) if estreito else LENTE

# defesa: de 0 a 1; 0 = sem armadura. conjunto: a armadura que está completa, ou "".
func dizer(defesa: float, conjunto := "") -> void:
	_defesa.visible = defesa > 0.0
	_defesa.text = "Defesa " + Ficha.por_extenso(defesa * 100.0) + "%" + ("" if conjunto == "" else "\nConjunto de " + conjunto)

func vestir(mao: StringName, segunda: StringName, casaco: bool, veste := {}, aceso := true) -> void:
	_boneco.equipar(mao, segunda)
	_boneco.agasalhar(casaco)
	_boneco.vestir(veste)
	_boneco.cinto.acender(aceso)

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	var de_lado := get_global_mouse_position().x - get_global_rect().get_center().x
	_boneco.rotation.y = lerp_angle(_boneco.rotation.y, clampf(de_lado / 500.0, -0.9, 0.9), minf(1.0, dt * 6.0))
	_boneco.animar(dt, false, false, 0.0)

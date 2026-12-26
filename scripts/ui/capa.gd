extends Control
class_name Capa
# O fundo do menu: três cenas da luta com o ogro, uma por vez, e o logo com a luz de cada uma.
# As imagens saem de fotos do próprio jogo. Aqui só se troca uma pela outra.

const CENAS := ["manha", "tarde", "noite"]
const FICA_S := 11.0
const PASSA_S := 1.6
const ANTES_S := 3.0   # começa a ler a próxima quando falta isto
const LOGO := Vector2(584, 130)
const CLAREIA_S := 0.6  # do fundo da abertura até a cena

static var arquivo := "user://capa.txt" if DisplayServer.get_name() != "headless" else ""  # qual foi a última; os testes não gravam
static var _ultima := -1
static var _abriu := false

var vez := 0
var logo := Control.new()  # quem põe na tela é o menu, em cima dos botões
var _fotos := Control.new()
var _ha := 0.0
var _pedida := -1  # a que está sendo lida

func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	if _ultima < 0:
		_ultima = int(FileAccess.get_file_as_string(arquivo)) if FileAccess.file_exists(arquivo) else 0
	vez = (_ultima + 1) % CENAS.size()
	_pedir(vez)  # em paralelo, enquanto o menu se monta
	logo.mouse_filter = MOUSE_FILTER_IGNORE
	logo.custom_minimum_size = LOGO
	logo.size_flags_horizontal = SIZE_SHRINK_BEGIN
	_fotos.set_anchors_preset(PRESET_FULL_RECT)
	_fotos.mouse_filter = MOUSE_FILTER_IGNORE
	_fotos.resized.connect(func() -> void: _fotos.pivot_offset = _fotos.size * Vector2(0.62, 0.5))  # chega perto da briga
	add_child(_fotos)
	var sombra := _imagem(GradientTexture2D.new(), TextureRect.STRETCH_SCALE)
	var degrade := Gradient.new()
	degrade.offsets = PackedFloat32Array([0.0, 0.26, 0.52])
	degrade.colors = PackedColorArray([Color(0.05, 0.04, 0.07, 0.62), Color(0.05, 0.04, 0.07, 0.4), Color(0.05, 0.04, 0.07, 0.0)])
	(sombra.texture as GradientTexture2D).gradient = degrade
	add_child(sombra)

# Com o resto do menu pronto: espera o pouco que faltar da primeira imagem.
func abrir() -> void:
	_receber()
	_lembrar()
	var t := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	t.tween_property(_fotos, "scale", Vector2.ONE * 1.05, 26.0)
	t.tween_property(_fotos, "scale", Vector2.ONE, 26.0)
	if not _abriu:  # vem da tela de abertura: a primeira cena muda a cada vez, então nasce da cor dela em vez de piscar
		_abriu = true
		var cor := ColorRect.new()
		cor.color = ProjectSettings.get_setting("application/boot_splash/bg_color")
		cor.set_anchors_preset(PRESET_FULL_RECT)
		cor.mouse_filter = MOUSE_FILTER_IGNORE
		get_parent().add_child(cor)
		var some := cor.create_tween()
		some.tween_property(cor, "modulate:a", 0.0, CLAREIA_S)
		some.tween_callback(cor.queue_free)

func _process(dt: float) -> void:
	passar(dt)

func passar(dt: float) -> void:
	_ha += dt
	var proxima := (vez + 1) % CENAS.size()
	if trocando():
		var quanto := smoothstep(0.0, PASSA_S, _ha)
		for no: Control in [_fotos, logo]:
			no.get_child(1).modulate.a = quanto
		if _ha >= PASSA_S:  # a que passou sai da memória
			for no: Control in [_fotos, logo]:
				no.get_child(0).free()
	elif _pedida < 0 and _ha > FICA_S - ANTES_S:
		_pedir(proxima)
	elif _ha > FICA_S and _leu(_foto(proxima)) and _leu(_nome(proxima)):
		_ha = 0.0
		vez = proxima
		_receber()
		_lembrar()
		for no: Control in [_fotos, logo]:
			no.get_child(1).modulate.a = 0.0

func trocando() -> bool:
	return _fotos.get_child_count() > 1

func quantas_na_memoria() -> int:
	return CENAS.filter(func(c: String) -> bool: return ResourceLoader.has_cached("res://assets/capa/%s.jpg" % c)).size()

# Onde a página é comprida, o nome encolhe.
func encolher(sim: bool) -> void:
	logo.custom_minimum_size = LOGO * (0.62 if sim else 1.0)

func _lembrar() -> void:
	_ultima = vez
	if arquivo != "":
		var f := FileAccess.open(arquivo, FileAccess.WRITE)
		if f != null:
			f.store_string(str(vez))

func _foto(qual: int) -> String:
	return "res://assets/capa/%s.jpg" % CENAS[qual]

func _nome(qual: int) -> String:
	return "res://assets/capa/logo_%s.png" % CENAS[qual]

func _leu(caminho: String) -> bool:
	return ResourceLoader.load_threaded_get_status(caminho) == ResourceLoader.THREAD_LOAD_LOADED

func _pedir(qual: int) -> void:
	_pedida = qual
	ResourceLoader.load_threaded_request(_foto(qual))
	ResourceLoader.load_threaded_request(_nome(qual))

func _receber() -> void:
	_fotos.add_child(_imagem(ResourceLoader.load_threaded_get(_foto(_pedida)), TextureRect.STRETCH_KEEP_ASPECT_COVERED))
	logo.add_child(_imagem(ResourceLoader.load_threaded_get(_nome(_pedida)), TextureRect.STRETCH_KEEP_ASPECT))
	_pedida = -1

func _imagem(textura: Texture2D, jeito: TextureRect.StretchMode) -> TextureRect:
	var i := TextureRect.new()
	i.texture = textura
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = jeito
	i.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	i.mouse_filter = MOUSE_FILTER_IGNORE
	i.set_anchors_preset(PRESET_FULL_RECT)
	return i

func _exit_tree() -> void:
	if _pedida >= 0:  # saiu com a próxima a caminho: recebe, senão ela fica pendurada
		ResourceLoader.load_threaded_get(_foto(_pedida))
		ResourceLoader.load_threaded_get(_nome(_pedida))

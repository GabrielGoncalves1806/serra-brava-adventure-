extends MaquinaViva
class_name PortalVivo
# O que se mexe no portal: a engrenagem gigante, as oito que rolam dentro dela, o anel que abre a tampa, a manivela com o pistão, o redemoinho e o painel. Só lê a conta.

const MEIO := Vector3(0, 1.47, 0)
const PEQUENA := Vector3(0.9645, 1.8695, 0)   # onde a do modelo nasce, a 22,5 graus
const MANIVELA := Vector3(1.1656, 2.6603, 0)
const PINO := Vector3(1.0551, 2.5829, 0.29)   # onde a biela prende na manivela, no modelo
const CRUZETA := Vector3(1.21, 1.9413, 0.29)  # e no pistão
const BIELA := 0.66
const ALAVANCA := Vector3(-1.1, 0.9887, 0.3792)
const PONTEIRO := Vector3(-1.33, 0.982, 0.3367)
const PLACA := Vector3(-1.235, 0.62, 0.4185)
const TOMBO := deg_to_rad(-9.0)               # a cabeça do painel é inclinada
const CHAMINES := [Vector3(-0.985, 2.96, -0.33), Vector3(-1.21, 2.72, -0.33)]
# voltas de cada uma por volta da gigante: é a conta dos dentes, 40 por fora, 80 por dentro, 8 nas pequenas, 64 no anel e 9 na manivela
const DA_PEQUENA := 80.0 / 8.0
const DO_ANEL := -80.0 / 64.0
const DA_MANIVELA := -40.0 / 9.0
const GIRA := 0.42         # rad por segundo da gigante, com a força cheia
const EMBALA := 1.6        # quão depressa ela pega o ritmo
const REDEMOINHO := 0.9    # rad por segundo
const RAIO := 0.88         # da tampa
const FOLHAS := 8
const TORCE := 1.0         # rad que a tampa gira abrindo
const SOBE := deg_to_rad(120.0)               # da alavanca
const AGULHA := deg_to_rad(188.0)             # do vermelho ao verde
const ALTO_DA_LETRA := 0.062                  # m
const LARGO_DA_PLACA := 0.36
const SOM := ["portal", -13.0, 16.0]
const LUZ := [Color("#5dffc4"), 1.1, 6.5]
const DE_DIA := 0.35                          # quanto do clarão sobra com sol

var gigante: MeshInstance3D
var anel: MeshInstance3D
var manivela: MeshInstance3D
var biela: MeshInstance3D
var haste: MeshInstance3D
var boca: MeshInstance3D
var alavanca: MeshInstance3D
var ponteiro: MeshInstance3D
var luz: MeshInstance3D
var miolo: MeshInstance3D
var pequenas: MultiMeshInstance3D
var placa := Label3D.new()
var girou := 0.0     # rad que a gigante já andou
var _brasas: MultiMeshInstance3D
var _folhas: Array[MultiMeshInstance3D] = []
var _clarao := OmniLight3D.new()
var _vapor: Fogo
var _som: AudioStreamPlayer3D
var _ritmo := 0.0
var _aberta := -1.0
var _forca := 0.0

func _init(dona: Estrutura) -> void:
	_dona = dona
	gigante = _peca("gigante_", MEIO)
	anel = _peca("anel_", MEIO)
	manivela = _peca("manivela_", MANIVELA)
	biela = _peca("biela_", PINO)
	haste = _peca("haste_", CRUZETA)
	boca = _peca("boca_", MEIO)
	miolo = _peca("miolo_", MEIO)
	alavanca = Obras.miuda(_peca("alavanca_", ALAVANCA))
	ponteiro = Obras.miuda(_peca("ponteiro_", PONTEIRO))
	luz = Obras.miuda(_peca("luz_", Vector3.ZERO))
	for m: MeshInstance3D in [anel, manivela, biela, haste, boca, miolo]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # a sombra é da gigante, da tampa e do corpo
	pequenas = _varias("pequena_", PEQUENA, FOLHAS)
	_brasas = _varias("quente_", PEQUENA, FOLHAS)
	for tom: String in ["folha_a_", "folha_b_"]:
		_folhas.append(_varias(tom, MEIO, FOLHAS / 2))
	placa.position = PLACA
	placa.rotation.x = TOMBO
	placa.modulate = Color("#f0e2bd")
	placa.outline_size = 0
	placa.font_size = 48
	placa.shaded = true
	placa.visibility_range_end = 14.0
	add_child(placa)
	_clarao.light_color = LUZ[0]
	_clarao.omni_range = LUZ[2]
	_clarao.position = Vector3(0, 0.8, 1.9)  # no chão da frente: colado nele, o latão ficava verde
	_clarao.distance_fade_enabled = true
	_clarao.distance_fade_begin = 30.0
	_clarao.distance_fade_length = 10.0
	_clarao.visible = false
	_clarao.add_to_group("clareia")
	add_child(_clarao)
	_vapor = Fogo.de_motor(CHAMINES[0])
	(_vapor.get_child(0) as CPUParticles3D).color_ramp.colors = PackedColorArray([Color(0.93, 0.95, 0.97, 0.0), Color(0.93, 0.95, 0.97, 0.34), Color(1, 1, 1, 0)])
	add_child(_vapor)
	_vapor.soltar_fumaca(false)
	_som = Sons.laco(SOM[0], SOM[1], SOM[2])
	add_child(_som)
	_girar(0.0)
	_abrir(0.0)

func _peca(comeco: String, pivo: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Obras.viva(&"portal", comeco, pivo)
	m.position = pivo
	add_child(m)
	return m

func _varias(comeco: String, pivo: Vector3, quantas: int) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.mesh = Obras.viva(&"portal", comeco, pivo)
	m.multimesh.instance_count = quantas
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

# Onde está a pequena de número k, com a gigante tendo andado isto. No vão dos dentes todas nascem iguais: de uma pra outra são nove oitavos de volta.
static func pequena_em(k: int, andou: float) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, andou * DA_PEQUENA), MEIO + (PEQUENA - MEIO).rotated(Vector3.BACK, TAU * k / FOLHAS))

# Uma folha da tampa: encolhe pra beirada enquanto gira, e o furo abre no meio.
static func folha_em(k: int, quanto: float) -> Transform3D:
	var meia := PI / FOLHAS
	var fina := 1.0 - 0.93 * quanto
	var encolhe := Transform3D(Basis.from_scale(Vector3(fina, 1.0, 1.0 - 0.4 * quanto)), Vector3(RAIO * (1.0 - fina), 0, 0))
	return Transform3D(Basis(Vector3.BACK, TAU * k / FOLHAS + meia + TORCE * quanto), MEIO) * encolhe * Transform3D(Basis(Vector3.BACK, -meia), Vector3.ZERO)

# Ele inteiro e aberto, numa malha só: o ícone, o item na mão e o fantasma.
static func inteiro(modelo: String) -> ArrayMesh:
	var partes := [[modelo, Transform3D(), {}, func(peca: String) -> bool: return not ["folha_", "miolo_", "pequena_", "quente_"].any(func(comeco: String) -> bool: return peca.begins_with(comeco))]]
	for k in FOLHAS:
		partes.append([modelo, pequena_em(k, 0.0) * Transform3D(Basis(), -PEQUENA), {}, func(peca: String) -> bool: return peca.begins_with("pequena_") or peca.begins_with("quente_")])
	return Modelos._juntar(partes)

# Onde o pino e a cruzeta estão: {pino, cruzeta}.
static func pistao(volta: float) -> Dictionary:
	var pino := MANIVELA + (PINO - MANIVELA).rotated(Vector3.BACK, volta)
	return {"pino": pino, "cruzeta": Vector3(CRUZETA.x, pino.y - sqrt(BIELA * BIELA - pow(pino.x - CRUZETA.x, 2.0)), CRUZETA.z)}

func _girar(quanto: float) -> void:
	girou = wrapf(girou + quanto, -TAU * 36.0, TAU * 36.0)  # em 36 voltas dela, todas fecham volta inteira
	gigante.rotation.z = wrapf(girou, -PI, PI)
	anel.rotation.z = wrapf(girou * DO_ANEL, -PI, PI)
	manivela.rotation.z = wrapf(girou * DA_MANIVELA, -PI, PI)
	for k in FOLHAS:
		pequenas.multimesh.set_instance_transform(k, pequena_em(k, girou))
	var p := pistao(manivela.rotation.z)
	biela.position = p["pino"]
	biela.rotation.z = _rumo(p["pino"], p["cruzeta"]) - _rumo(PINO, CRUZETA)
	haste.position = p["cruzeta"]

static func _rumo(de: Vector3, ate: Vector3) -> float:
	return atan2(ate.y - de.y, ate.x - de.x)

func _abrir(quanto: float) -> void:
	if is_equal_approx(quanto, _aberta):
		return
	_aberta = quanto
	var q := smoothstep(0.0, 1.0, quanto)
	for k in FOLHAS:
		_folhas[k % 2].multimesh.set_instance_transform(k / 2, folha_em(k, q))
	miolo.visible = q < 0.12
	miolo.scale = Vector3.ONE * maxf(0.01, 1.0 - q / 0.12)
	boca.visible = q > 0.0
	_clarao.visible = q > 0.05

func _process(dt: float) -> void:
	var p := Jogo.fabrica.peca(_dona) as Portal if Jogo.fabrica != null else null
	if p == null or Jogo.portais == null:
		return
	if not a_vista():
		_vapor.soltar_fumaca(false)
		_som.stream_paused = true
		return
	var chega := maxf(Jogo.portais.passo(_dona), Jogo.fabrica.quanto(_dona))  # com energia e sem ter pra onde ir, ele roda de tampa fechada
	_ritmo = lerpf(_ritmo, chega, 1.0 - exp(-EMBALA * dt))
	_som.stream_paused = _ritmo < 0.02
	_som.pitch_scale = lerpf(0.7, 1.0, clampf(_ritmo, 0.0, 1.0))
	if _ritmo > 0.004:
		_girar(GIRA * _ritmo * dt)
	_abrir(p.aberto)
	if boca.visible:
		boca.rotation.z = wrapf(boca.rotation.z + REDEMOINHO * dt, -PI, PI)
		_clarao.light_energy = LUZ[1] * p.aberto * (1.0 if _no_escuro() else DE_DIA) * (1.0 + 0.08 * sin(Jogo.tempo * 2.3))
	luz.visible = chega > 0.0
	_brasas.visible = chega > 0.0
	if _brasas.visible:
		for k in FOLHAS:
			_brasas.multimesh.set_instance_transform(k, pequena_em(k, girou))
	_vapor.soltar_fumaca(chega > 0.0)
	alavanca.rotation.x = lerpf(alavanca.rotation.x, 0.0 if _dona.desligada else -SOBE, 1.0 - exp(-12.0 * dt))
	_forca = lerpf(_forca, chega, 1.0 - exp(-4.0 * dt))
	var treme := sin(Jogo.tempo * 9.0) * 0.02 if chega > 0.0 else 0.0
	var deitado := Basis(Vector3.RIGHT, TOMBO)
	ponteiro.basis = deitado * Basis(Vector3.BACK, -AGULHA * _forca + treme) * deitado.inverse()
	_escrever()

func _no_escuro() -> bool:
	return Relogio.e_noite() or _dona.get_meta("camada", 1) == Mundo.SEM_SOL

func _escrever() -> void:
	var outro: Estrutura = Jogo.portais.destino(_dona)
	var texto := Portais.de(outro).nome.to_upper() if outro != null else "SEM DESTINO"
	if placa.text == texto:
		return
	placa.text = texto
	var letra := ThemeDB.fallback_font.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, placa.font_size)
	placa.pixel_size = minf(ALTO_DA_LETRA / letra.y, LARGO_DA_PLACA / maxf(1.0, letra.x))

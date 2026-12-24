extends ObjetoMundo
class_name Estrutura
# O que o jogador constrói. Algumas são estação de fabricar.

const ESTRUTURAS := {
	"cerca": {"nome": "cerca", "vida": 6, "altura": 2, "ferramenta": "axe", "solta": {"cerca": 1}, "caixa": Vector3(.6, 1.1, .6)},
	"fogueira": {"nome": "fogueira", "vida": 6, "altura": 2, "ferramenta": "axe", "solta": {"fogueira": 1},
		"caixa": Vector3(.9, .7, .9), "estacao": "fire", "alcance": 4.0, "escala": .65},
	"fornalha": {"nome": "fornalha", "vida": 6, "altura": 2, "ferramenta": "axe", "solta": {"fornalha": 1},
		"caixa": Vector3(1, 1.4, 1), "estacao": "furn", "alcance": 4.5, "escala": .65},
	"oficina": {"nome": "oficina", "vida": 6, "altura": 2, "ferramenta": "axe", "solta": {"oficina": 1},
		"caixa": Vector3(1, .9, 1), "estacao": "workshop", "alcance": 5.0, "escala": .6},
	"canteiro": {"nome": "canteiro", "vida": 3, "ferramenta": "hoe", "solta": {}, "caixa": Vector3(1, .3, 1)},
}

var giro := 0  # quartos de volta
var _malha := MeshInstance3D.new()
var _luz: OmniLight3D
const PES_POR_FILEIRA := {"cenoura": 3, "batata": 2, "milho": 2}
const MEIO_CRESCIDA := 0.4
var cultura := ""  # "" = canteiro vazio
var plantado_em := 0.0
var _planta: MeshInstance3D
var _estagio := 0  # 1 = broto, 2 = meio, 3 = pronta

func dados() -> Dictionary:
	return ESTRUTURAS[tipo]

func _visual() -> void:
	_malha.mesh = Modelos.malha(tipo)
	_malha.rotation.y = giro * PI / 2.0
	_malha.scale = Vector3.ONE * dados().get("escala", 1.0)
	add_child(_malha)
	add_to_group("construcao")
	if tipo == "fogueira":
		_luz = OmniLight3D.new()
		_luz.position.y = 0.8
		_luz.light_color = Color("#ffb060")
		_luz.omni_range = 7.0
		add_child(_luz)

# Cerca estica a trave pra cada vizinha.
func ligar_cerca(vizinhas: Array) -> void:
	var partes: Array = Modelos.PARTES["cerca"].duplicate()
	for d: Vector3i in vizinhas:
		for y: float in [.55, .95]:
			partes.append([.5 if d.x != 0 else .1, .12, .5 if d.z != 0 else .1, d.x * .25, y, d.z * .25, "#8a6038"])
	_malha.rotation.y = 0.0
	_malha.mesh = Malha.voxels(partes)

func texto_acao() -> String:
	if tipo == "canteiro":
		return "Colher " + cultura if crescimento() >= 1.0 else ""
	return "Usar " + String(dados()["nome"]) if dados().has("estacao") else ""

func interagir(_jogador: Node) -> void:
	if tipo == "canteiro":
		if crescimento() >= 1.0:
			Jogo.drops.soltar(StringName(cultura), int(Dados.const_("colheita")[cultura]), position + Vector3.UP)
			Jogo.drops.soltar(StringName("semente_" + cultura), 1, position + Vector3.UP)
			cultura = ""
		return
	if dados().has("estacao"):
		Eventos.estacao_aberta.emit(StringName(dados()["estacao"]))

func plantar(nova: String, quando: float) -> void:
	cultura = nova
	plantado_em = quando
	if _planta == null:
		_planta = MeshInstance3D.new()
		add_child(_planta)
	_estagio = 0
	_mostrar_planta()

func _mostrar_planta() -> void:
	_planta.visible = cultura != ""
	if cultura == "":
		return
	var c := crescimento()
	var estagio := 1 if c < MEIO_CRESCIDA else (2 if c < 1.0 else 3)
	if estagio != _estagio:
		_estagio = estagio
		var nome := "broto" if estagio == 1 else "%s_%d" % [cultura, estagio]
		_planta.mesh = Modelos.horta(nome, PES_POR_FILEIRA[cultura], hash(celula) % 4)
	# dentro do estágio ela ainda estica um pouco, pra não crescer só aos pulos
	var dentro := c / MEIO_CRESCIDA if estagio == 1 else (c - MEIO_CRESCIDA) / (1.0 - MEIO_CRESCIDA)
	_planta.scale.y = lerpf(0.7, 1.0, dentro)

# 0 = acabou de plantar, 1 = pronto pra colher
func crescimento() -> float:
	if cultura == "":
		return 0.0
	return clampf((Jogo.tempo - plantado_em) / float(Dados.const_("cultura_segundos")[cultura]), 0.0, 1.0)

func _process(dt: float) -> void:
	super(dt)
	if _luz != null:
		_luz.light_energy = 1.0 + 0.2 * sin(Jogo.tempo * 11.0) + 0.1 * sin(Jogo.tempo * 23.0)
	if _planta != null:
		_mostrar_planta()

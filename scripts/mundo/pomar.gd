extends Node3D
class_name Pomar
# As árvores e os arbustos que alguém plantou: muda, metade do tamanho e de verdade. Os que nascem com a ilha são dos Objetos.
# No save, o lugar é contado do centro da ilha: se o mapa crescer em volta, nada sai do lugar.

const MUDAS := {&"muda_arvore": "arvore", &"muda_mata": "arvore_mata", &"muda_pinheiro": "pinheiro_neve", &"muda_brejo": "arvore_brejo", &"muda_dourada": "arvore_outono", &"muda_bordo": "bordo", &"muda_arbusto": "arbusto"}
const SOLO := [Mundo.Bloco.GRAMA, Mundo.Bloco.TERRA, Mundo.Bloco.LAMA, Mundo.Bloco.NEVE]
const NO_MEIO := 0.4          # quanto do tempo até a segunda fase
const CONFERE_S := 2.0
const LONGE_DA_CASA := 3      # blocos livres entre o tronco e a casa: cabe a copa mais larga, e a porta fica livre
const LONGE_DE_GENTE := 2.0   # m, no plano
const LONGE_DO_COMECO := 2.5
const COPA_EM_VOLTA := 2      # blocos que a copa mais larga alcança pros lados
const COPA_DE := 3            # e a altura em que ela se abre
const COPA_ATE := 5

var _mundo: Mundo
var _objetos: Objetos
var _pes: Dictionary = {}     # Vector3i -> {muda, em (Jogo.tempo em que foi plantada), fase (0 a 2), no: ObjetoMundo, adubada (só se já levou adubo)}
var _conferir_em := 0.0

func _init(objetos: Objetos) -> void:
	_objetos = objetos

func montar(mundo: Mundo) -> void:
	_mundo = mundo
	add_to_group("persistente")

# Mudas que caem de uma árvore: pouco mais de uma em média, pra quem replanta não ficar no prejuízo.
static func quantas() -> int:
	var sorte := randf()
	return 0 if sorte < 0.2 else (1 if sorte < 0.65 else 2)

static func tipo_na_fase(muda: StringName, fase: int) -> String:
	return [String(muda), "meia_" + String(muda).trim_prefix("muda_"), MUDAS[muda]][fase]

func em(c: Vector3i) -> ObjetoMundo:
	return _pes[c]["no"] if _pes.has(c) else null

# O tipo da árvore já crescida nesta célula, ou "".
func copa_em(c: Vector3i) -> String:
	return MUDAS[_pes[c]["muda"]] if _pes.has(c) and _pes[c]["fase"] == 2 and e_arvore(_pes[c]["muda"]) else ""

func vazio() -> bool:
	return _pes.is_empty()

func no_chunk(c: Vector2i) -> Array:
	return _pes.values().map(func(pe: Dictionary) -> ObjetoMundo: return pe["no"]).filter(func(o: ObjetoMundo) -> bool: return Objetos._chunk(o.celula) == c)

static func e_arvore(muda: StringName) -> bool:
	return MUDAS[muda] != "arbusto"

# Tem árvore plantada encostada nesta célula, de qualquer tamanho?
func encostada(p: Vector3i) -> bool:
	return _em_volta(p, 1, -1, 1).any(func(c: Vector3i) -> bool: return _pes.has(c) and e_arvore(_pes[c]["muda"]))

static func _em_volta(p: Vector3i, longe: int, de: int, ate: int) -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	for x in range(-longe, longe + 1):
		for z in range(-longe, longe + 1):
			for y in range(de, ate + 1):
				lista.append(p + Vector3i(x, y, z))
	return lista

# "" = pode.
func pode_plantar(muda: StringName, p: Vector3i) -> String:
	if not Mundo.dentro(p) or _mundo.bloco(p) != Mundo.Bloco.AR or _mundo.ocupados.has(p):
		return "Não cabe aqui"
	if _mundo.selado(p):
		return Selo.AVISO
	if not _mundo.bloco(p + Vector3i.DOWN) in SOLO:
		return "Só dá pra plantar na terra"
	if _mundo.altura(p.x, p.z) > p.y or _mundo.coberto(Vector3(p)):
		return "Precisa de céu aberto"
	if not e_arvore(muda):
		return ""
	if Vector2(p.x - Mundo.MEIO, p.z - Mundo.MEIO).length() <= LONGE_DO_COMECO:
		return "Aqui é onde se acorda"
	if _em_volta(p, 1, -1, 1).any(func(c: Vector3i) -> bool: return _objetos.copa_em(c) != "") or encostada(p):
		return "Muito perto de outra árvore"
	return _espaco(p)

# Cabe uma árvore de verdade aqui? O morro do lado não atrapalha embaixo; o bloco que alguém pôs, sim.
func _espaco(p: Vector3i) -> String:
	for c in _em_volta(p, LONGE_DA_CASA, -1, COPA_ATE + 1):
		if _mundo.ocupados.get(c) is Peca:
			return "Muito perto da casa"
	for y in range(1, COPA_DE + 1):
		if _mundo.ocupados.has(p + Vector3i(0, y, 0)):
			return "Precisa de mais espaço em cima"
	for c in _em_volta(p, COPA_EM_VOLTA, 1, COPA_ATE):
		if _mundo.solido(c) and (c.y >= p.y + COPA_DE or _mundo.diferencas.has(Mundo.indice(c)) or c.x == p.x and c.z == p.z):
			return "Precisa de mais espaço em cima"
	return ""

func plantar(muda: StringName, p: Vector3i) -> void:
	_pes[p] = {"muda": muda, "em": Jogo.tempo, "fase": 0}
	_mostrar(p)
	Sons.tocar("golpe_terra", Vector3(p) + Vector3(0.5, 0, 0.5))
	Eventos.fez.emit("plantou_muda", 1)

func adubada(p: Vector3i) -> bool:
	return _pes.has(p) and _pes[p].get("adubada", false)

# "" = pode. Árvore da ilha, não: só o que alguém plantou.
func pode_adubar(p: Vector3i) -> String:
	if not _pes.has(p):
		return "Só dá pra adubar o que alguém plantou"
	if _mundo.selado(p):
		return Selo.AVISO
	if _pes[p]["fase"] == 2:
		return "Já cresceu tudo"
	return "Já está pronta pra crescer: falta espaço em volta" if Jogo.tempo - _pes[p]["em"] >= _inteiro() else ""

# Um pedaço da espera de uma vez, o `aduba` do item, como no canteiro. "" = adubou.
func adubar(p: Vector3i, com: StringName) -> String:
	var problema := pode_adubar(p)
	if problema != "":
		return problema
	_pes[p]["em"] -= _inteiro() * float(Dados.item(com)["aduba"])
	_pes[p]["adubada"] = true
	_conferir_em = 0.0  # se já dá pra crescer, cresce à vista
	var meio := Vector3(p) + Vector3(0.5, 0, 0.5)
	Lascas.do_objeto(self, "adubo", meio + Vector3(0, 0.35, 0), Vector3.UP, true)
	Sons.tocar("golpe_terra", meio)
	Eventos.coisa_mudou.emit(_pes[p]["no"])
	return ""

func _mostrar(p: Vector3i, fruta_em := 0.0) -> void:
	var pe: Dictionary = _pes[p]
	var o := ObjetoMundo.new()
	o.configurar(tipo_na_fase(pe["muda"], pe["fase"]), p)
	o.fruta_em = fruta_em
	o.fincar(_mundo)
	o.destruido.connect(_ao_destruir)
	pe["no"] = o
	add_child(o)
	_objetos.entrou(o)

func _ao_destruir(o: ObjetoMundo) -> void:
	_pes.erase(o.celula)
	_objetos.saiu(o)
	_objetos.adiar(o.celula)

func _process(_dt: float) -> void:
	if Jogo.tempo >= _conferir_em:
		_conferir_em = Jogo.tempo + CONFERE_S
		crescer()

# Segundos da muda até a árvore.
static func _inteiro() -> float:
	return Objetos.DIAS_PRA_RENASCER * Dados.const_("dia_segundos")

func crescer() -> void:
	var inteiro := _inteiro()
	for p: Vector3i in _pes.keys():
		var pe: Dictionary = _pes[p]
		var idade: float = (Jogo.tempo - pe["em"]) / inteiro
		var fase := 2 if idade >= 1.0 else (1 if idade >= NO_MEIO else 0)
		if fase == 2 and pe["fase"] < 2 and e_arvore(pe["muda"]) and (_alguem_perto(p) or _espaco(p) != ""):
			fase = 1  # espera a vez
		if fase > pe["fase"]:
			_objetos.saiu(pe["no"])
			pe["no"].arrancar()
			pe["fase"] = fase
			_mostrar(p)
			if fase == 2:
				Eventos.fez.emit("cresceu_muda", 1)

# Gente ou bicho: o tronco não nasce em cima de ninguém.
func _alguem_perto(p: Vector3i) -> bool:
	var aqui := Vector2(p.x + 0.5, p.z + 0.5)
	var corpos: Array = []  # sem tipo: entra gente e bicho
	corpos.append_array(Jogo.pessoas.filter(func(x: Variant) -> bool: return is_instance_valid(x)))
	if is_instance_valid(Jogo.jogador):
		corpos.append(Jogo.jogador)
	if is_instance_valid(Jogo.fauna):
		corpos.append_array(Jogo.fauna.bichos)
	return corpos.any(func(x: Node) -> bool:
		return x.corpo != null and Vector2(x.corpo.position.x, x.corpo.position.z).distance_to(aqui) < LONGE_DE_GENTE)

# Visitando: o que há plantado nesta célula na ilha de quem hospeda. linha: a de `linha`, [] = nada.
func por_de_fora(c: Vector3i, dela: Array, pancada: Vector3) -> void:
	if dela.is_empty():
		if _pes.has(c):
			_pes[c]["no"].sumir(pancada)
		return
	var muda := StringName(dela[0])
	if not MUDAS.has(muda):
		return
	var pe: Dictionary = _pes.get(c, {})
	var fase := clampi(dela[5], 0, 2)
	if pe.is_empty() or pe["muda"] != muda or pe["fase"] != fase:
		if not pe.is_empty():
			_objetos.saiu(pe["no"])
			pe["no"].arrancar()
		_pes[c] = {"muda": muda, "fase": fase, "em": dela[4]}
		_mostrar(c, dela[6])
	_pes[c].merge({"em": dela[4], "adubada": dela[7]}, true)
	var no: ObjetoMundo = _pes[c]["no"]
	no.ficou_com(dela[8], pancada)
	if no.fruta_em != dela[6]:
		no.fruta_em = dela[6]

# Como na partida, mais se foi adubada e a vida de agora. [] = nada plantado aqui.
func linha(c: Vector3i) -> Array:
	if not _pes.has(c):
		return []
	var pe: Dictionary = _pes[c]
	return [String(pe["muda"]), c.x, c.y, c.z, pe["em"], pe["fase"], pe["no"].fruta_em, adubada(c), pe["no"].vida]

func id_save() -> StringName:
	return &"pomar"

# Cada pé: muda, x, y, z, quando foi plantada, fase, quando a fruta volta e, só no que foi adubado, true.
func salvar() -> Dictionary:
	var lista: Array = []
	for p: Vector3i in _pes:
		var pe: Dictionary = _pes[p]
		lista.append([String(pe["muda"]), p.x - Mundo.MEIO, p.y, p.z - Mundo.MEIO, pe["em"], pe["fase"], pe["no"].fruta_em])
		if adubada(p):
			lista[-1].append(true)
	return {"lista": lista}

func carregar(d: Dictionary) -> void:
	for pe: Dictionary in _pes.values():
		_objetos.saiu(pe["no"])
		pe["no"].arrancar()
	_pes.clear()
	for l: Variant in d.get("lista", []):
		if not l is Array or l.size() < 7 or not MUDAS.has(StringName(str(l[0]))):
			continue
		var p := Vector3i(int(l[1]) + Mundo.MEIO, int(l[2]), int(l[3]) + Mundo.MEIO)
		if Mundo.dentro(p):
			_pes[p] = {"muda": StringName(str(l[0])), "em": float(l[4]), "fase": clampi(int(l[5]), 0, 2), "adubada": l.size() > 7 and l[7] == true}
			_mostrar(p, float(l[6]))

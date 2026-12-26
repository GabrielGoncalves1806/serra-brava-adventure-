extends RefCounted
class_name Acoes
# Quebrar e colocar. Devolvem "" quando deu certo ou o motivo, pra mostrar na tela.

const RECUPERA_S := 5.0
const SEM_FOLEGO := 0.7  # abaixo disto, metade do dano em bicho
# vida, item que solta, quantos, tier mínimo de picareta
const BLOCOS := {
	Mundo.Bloco.GRAMA: [3, &"terra", 1, 0],
	Mundo.Bloco.TERRA: [3, &"terra", 1, 0],
	Mundo.Bloco.PEDRA: [120, &"pedra", 1, 0],
	Mundo.Bloco.RUINA: [150, &"pedra", 1, 1],
	Mundo.Bloco.NEVE: [2, &"", 0, 0],  # derrete na mão
	Mundo.Bloco.LAMA: [3, &"terra", 1, 0],
	Mundo.Bloco.TABUA: [4, &"bloco_tabua", 1, 0],
	Mundo.Bloco.TIJOLO: [12, &"tijolo_pedra", 1, 0],
	Mundo.Bloco.COBRE: [24, &"cobre", 3, 2],
	Mundo.Bloco.ESTANHO: [26, &"estanho", 3, 2],
	Mundo.Bloco.FERRO: [30, &"ferro", 3, 3],
	Mundo.Bloco.CARVAO: [12, &"carvao_pedra", 3, 1],
}
# Pedra e ruína têm conta própria, pra cada picareta nova valer: na pedra são 12 golpes sem ela, e 8, 5, 3 e 2 com as quatro.
const DANO_NA_PEDRA := [10, 15, 24, 40, 60]  # por tier; 0 = sem picareta

# O que se coloca solto, e o bloco que vira.
const SOLTOS := {&"terra": Mundo.Bloco.TERRA, &"bloco_tabua": Mundo.Bloco.TABUA, &"pedra": Mundo.Bloco.PEDRA, &"tijolo_pedra": Mundo.Bloco.TIJOLO}

var mundo: Mundo
var mao: StringName = &""  # id do item na mão
var _bloco := Vector3i(-1, -1, -1)
var _dano := 0
var _ultimo := 0.0

# forca: quanto vale o golpe de luta, em dano e empurrão.
func golpear(alvo: Dictionary, quem: Jogador = null, forca := 1.0) -> String:
	var autor := quem if quem != null else Jogo.jogador
	var item := quem.mao() if quem != null else mao
	if alvo.is_empty():
		return ""
	if alvo.has("bicho") or alvo.get("objeto") != null:
		return Pedidos.aplicar({
			"tipo": &"golpear", "celula": alvo.get("bloco"), "alvo": alvo,
			"item": item, "quem": autor, "forca": clampf(forca, 1.0, Golpe.FORTE)
		}, _aplicar_pedido)
	return Pedidos.aplicar({
		"tipo": &"quebrar", "celula": alvo["bloco"], "face": alvo["normal"],
		"item": item, "quem": autor
	}, _aplicar_pedido)

# Os números de cada arma moram em data/itens.json.
static func dano_em_bicho(id: StringName) -> float:
	return Dados.item(id).get("dano", 1.0)

static func alcance_em_bicho(id: StringName) -> float:
	return Dados.item(id).get("alcance", 2.3)

# Espada só fere bicho e corta mato: no resto faz barulho e não tira nada.
static func so_luta(id: StringName) -> bool:
	return Dados.item(id).get("tool", "") == "sword"

func _golpear_bloco(p: Vector3i, face: Vector3i, item: StringName) -> String:
	var id := mundo.bloco(p)
	if not Mundo.dentro(p) or not BLOCOS.has(id):
		return ""
	var meio := Vector3(p) + Vector3.ONE * 0.5
	if so_luta(item):
		Lascas.do_bloco(mundo, id, meio + Vector3(face) * 0.52, Vector3(face), false)
		Sons.golpe(_som(id), meio, false)
		return ""
	var em_cima: Variant = mundo.ocupados.get(p + Vector3i.UP)
	if em_cima != null and not (em_cima is Estrutura and em_cima.giro >= 4):  # tocha de parede não atrapalha
		return "Tem coisa em cima"
	var info := Dados.item(item)
	var picareta: int = info.get("tier", 0) if info.get("tool", "") == "pick" else 0
	if picareta < BLOCOS[id][3]:
		return "Precisa de " + Dados.nome(StringName("picareta%d" % BLOCOS[id][3])).to_lower()
	if p != _bloco or Jogo.tempo - _ultimo >= RECUPERA_S:
		_dano = 0
	_bloco = p
	_ultimo = Jogo.tempo
	var na_pedra := id == Mundo.Bloco.PEDRA or id == Mundo.Bloco.RUINA
	_dano += DANO_NA_PEDRA[picareta] if na_pedra else ObjetoMundo.DANO[picareta]
	var quebrou: bool = _dano >= BLOCOS[id][0]
	Lascas.do_bloco(mundo, id, meio + Vector3(face) * (0.35 if quebrou else 0.52), Vector3(face), quebrou)
	Sons.golpe(_som(id), meio, quebrou)
	if quebrou:
		_dano = 0
		mundo.definir_bloco(p, Mundo.Bloco.AR)
		if BLOCOS[id][2] > 0:
			Jogo.drops.soltar(BLOCOS[id][1], BLOCOS[id][2], Vector3(p) + Vector3(0.5, 0.3, 0.5))
			Eventos.extraiu.emit(BLOCOS[id][1])
	return ""

static func _som(id: int) -> String:
	if id == Mundo.Bloco.TABUA:
		return "madeira"
	var macio := id <= Mundo.Bloco.TERRA or id in [Mundo.Bloco.NEVE, Mundo.Bloco.LAMA]
	return "pedra" if id in [Mundo.Bloco.PEDRA, Mundo.Bloco.RUINA, Mundo.Bloco.TIJOLO, Mundo.Bloco.CARVAO] else ("terra" if macio else "metal")

# 1 = inteiro, 0 = quebrou. Pra barrinha na tela.
func vida_restante(alvo: Dictionary) -> float:
	if alvo.is_empty():
		return 1.0
	if alvo.has("bicho"):
		return alvo["bicho"].vida / alvo["bicho"].vida_cheia()
	if alvo["objeto"] != null:
		return (alvo["objeto"] as ObjetoMundo).vida_restante()
	if alvo["bloco"] != _bloco or _dano == 0 or Jogo.tempo - _ultimo >= RECUPERA_S:
		return 1.0
	return 1.0 - float(_dano) / BLOCOS[mundo.bloco(_bloco)][0]

func colocar(alvo: Dictionary, quem: Jogador = null) -> String:
	var autor := quem if quem != null else Jogo.jogador
	var item := quem.mao() if quem != null else mao
	if item == Barcos.ITEM:
		return Pedidos.aplicar({"tipo": &"barco", "item": item, "quem": autor}, func(_p: Dictionary) -> String: return Jogo.barcos.lancar(autor))
	if Peca.e_peca(item):
		var vaga: Dictionary = Jogo.construcao.vaga(autor)
		if vaga.is_empty():
			return Encaixe.ONDE["fundacao" if item == &"fundacao" else Peca.forma(item)]
		return Pedidos.aplicar({"tipo": &"peca", "celula": vaga["p"], "item": item, "quem": autor, "giro": vaga["dir"]}, _aplicar_pedido)
	if alvo.is_empty() or alvo.get("objeto") != null and not alvo["objeto"] is Peca or alvo.get("normal") == Vector3i.ZERO:
		return ""
	return Pedidos.aplicar({
		"tipo": &"colocar", "celula": alvo["bloco"], "face": alvo["normal"],
		"item": item, "quem": autor, "giro": Jogo.construcao.giro if Jogo.construcao != null else 0
	}, _aplicar_pedido)

func _aplicar_pedido(pedido: Dictionary) -> String:
	var item: StringName = pedido["item"]
	var autor: Jogador = pedido["quem"]
	if pedido["tipo"] == &"golpear":
		var alvo: Dictionary = pedido["alvo"]
		if alvo.has("bicho"):
			var cansado := autor.estamina < SEM_FOLEGO
			var forca: float = pedido["forca"]
			(alvo["bicho"] as Animal).apanhar(dano_em_bicho(item) * forca * (0.5 if cansado else 1.0), autor.golpe.de_onde(), forca)
			return ""
		var objeto: ObjetoMundo = alvo["objeto"]
		if so_luta(item) and objeto.dados().has("vida") and not objeto.dados().has("mole"):
			objeto._apanhar(0.02, autor)
			Sons.golpe(objeto.tipo, objeto.position, false)
			return "Espada não corta nem minera"
		return objeto.golpear(item, autor)
	var celula: Vector3i = pedido["celula"]
	if pedido["tipo"] == &"peca":
		return _erguer(item, celula, pedido["giro"], autor)
	var face: Vector3i = pedido["face"]
	if pedido["tipo"] == &"quebrar":
		return _golpear_bloco(celula, face, item)
	return _colocar(celula + face, item, autor, pedido["giro"], face)

func _erguer(item: StringName, p: Vector3i, dir: int, autor: Jogador) -> String:
	var problema: String = Jogo.construcao.pode_colocar(item, p, dir)
	if problema == "" and autor.inventario.remover(item, 1):
		Jogo.construcao.colocar(item, p, dir)
	return problema

func _plantar(p: Vector3i, item: StringName, autor: Jogador, face: Vector3i) -> String:
	var problema: String = Jogo.pomar.pode_plantar(item, p) if face == Vector3i.UP else "Só dá pra plantar na terra"
	if problema == "" and autor.inventario.remover(item, 1):
		Jogo.pomar.plantar(item, p)
	return problema

func _colocar(p: Vector3i, item: StringName, autor: Jogador, giro: int, face: Vector3i) -> String:
	if Pomar.MUDAS.has(item):
		return _plantar(p, item, autor, face)
	var construir := Construcao.conhece(item)
	if not SOLTOS.has(item) and not construir:
		return ""
	if construir:
		var onde: Dictionary = Jogo.construcao.encaixe(item, p, giro, autor.corpo.position, face)
		return _erguer(item, onde["p"], onde["dir"], autor)
	if not Mundo.dentro(p) or mundo.solido(p) or mundo.ocupados.has(p):
		return "Não cabe aqui"
	if autor.ocupa(p):
		return "Você está em cima"
	for pessoa: Pessoa in Jogo.pessoas:
		if is_instance_valid(pessoa) and pessoa.ocupa(p):
			return "Tem alguém em cima"
	if autor.inventario.remover(item, 1):
		mundo.definir_bloco(p, SOLTOS[item])
		Sons.tocar("colocar", Vector3(p) + Vector3.ONE * 0.5)
		if item != &"terra":
			Eventos.fez.emit("ergueu", 1)
	return ""

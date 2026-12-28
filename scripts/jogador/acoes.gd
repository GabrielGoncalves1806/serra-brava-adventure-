extends RefCounted
class_name Acoes
# Quebrar e colocar. Devolvem "" quando deu certo ou o motivo, pra mostrar na tela.

const RECUPERA_S := 5.0
const SEM_FOLEGO := 0.7  # abaixo disto, metade do dano em bicho
# dureza (Regua.GOLPES), item que solta, quantos
const BLOCOS := {
	Mundo.Bloco.GRAMA: ["terra", &"terra", 1],
	Mundo.Bloco.TERRA: ["terra", &"terra", 1],
	Mundo.Bloco.PEDRA: ["pedra", &"pedra", 1],
	Mundo.Bloco.RUINA: ["rocha", &"pedra", 1],
	Mundo.Bloco.NEVE: ["neve", &"", 0],  # derrete na mão
	Mundo.Bloco.LAMA: ["terra", &"barro", 1],
	Mundo.Bloco.GELO: ["pedra", &"", 0],  # derrete também
	Mundo.Bloco.BRASA: ["pedra", &"pedra", 1],
	Mundo.Bloco.QUEIMADA: ["pedra", &"pedra", 1],
	Mundo.Bloco.AREIA: ["terra", &"areia", 1],
	Mundo.Bloco.TERRA_VERMELHA: ["terra", &"terra_vermelha", 1],
	Mundo.Bloco.AZULEJO: ["tijolo", &"azulejo", 1],
	Mundo.Bloco.TABUA: ["tabua", &"bloco_tabua", 1],
	Mundo.Bloco.LISA: ["tabua", &"tabua_lisa", 1],
	Mundo.Bloco.TRONCO: ["tabua", &"bloco_tronco", 1],
	Mundo.Bloco.TIJOLO: ["tijolo", &"tijolo_pedra", 1],
	Mundo.Bloco.BARRO: ["tijolo", &"tijolo_barro", 1],
	Mundo.Bloco.COBRE: ["cobre", &"cobre", 3],
	Mundo.Bloco.ESTANHO: ["estanho", &"estanho", 3],
	Mundo.Bloco.FERRO: ["ferro", &"ferro", 3],
	Mundo.Bloco.CARVAO: ["carvao", &"carvao_pedra", 3],
}

# O que se coloca solto, e o bloco que vira.
const SOLTOS := {&"terra": Mundo.Bloco.TERRA, &"barro": Mundo.Bloco.LAMA, &"areia": Mundo.Bloco.AREIA, &"terra_vermelha": Mundo.Bloco.TERRA_VERMELHA, &"azulejo": Mundo.Bloco.AZULEJO, &"bloco_tabua": Mundo.Bloco.TABUA, &"pedra": Mundo.Bloco.PEDRA, &"tijolo_pedra": Mundo.Bloco.TIJOLO, &"tijolo_barro": Mundo.Bloco.BARRO, &"telha": Formas.TELHA, &"tabua_lisa": Mundo.Bloco.LISA,
	&"bloco_tronco": Mundo.Bloco.TRONCO, &"vidro": Formas.VIDRO, &"janela": Formas.JANELA, &"pilar_madeira": Formas.PILAR, &"pilar_pedra": Formas.COLUNA,
	&"viga": Formas.VIGA, &"arco_tijolo": Formas.ARCO, &"arco_barro": Formas.ARCO + 1,
	# os cortes, na ordem de Cortes.DE_QUE; o número final sai de como se coloca
	&"meio_tabua": Formas.CORTE, &"escada_tabua": Formas.CORTE + 2, &"meio_pedra": Formas.CORTE + 16, &"escada_pedra": Formas.CORTE + 18,
	&"meio_tijolo": Formas.CORTE + 32, &"escada_tijolo": Formas.CORTE + 34, &"meio_barro": Formas.CORTE + 48, &"escada_barro": Formas.CORTE + 50}

# O mesmo pra qualquer bloco: o que não enche a célula tem a dureza do material e devolve a si mesmo. [] = não se quebra.
static func quebra(id: int) -> Array:
	if id < Formas.DE:
		return BLOCOS.get(id, [])
	if Formas.base(id) in [Formas.CORDA, Formas.CORDA + 1, Formas.COGUMELO]:
		return []
	var solta: Variant = SOLTOS.find_key(Formas.base(id))
	return [_do_que_se_assenta(Formas.material(id)), solta, 1] if solta != null else BLOCOS[Formas.material(id)]  # parapeito de gelo: derrete na mão

# Pedra bruta cortada já não é rocha do morro: sai depressa como o resto da obra.
static func _do_que_se_assenta(material: int) -> String:
	return "tijolo" if material == Mundo.Bloco.PEDRA else BLOCOS[material][0]

var mundo: Mundo
var mao: StringName = &""  # id do item na mão
var posto := Vector3i.MIN  # onde foi o último bloco, e em que jeito
var jeito_posto := 0
var mirado_posto := Vector3i.ZERO  # de onde a fila segue: ver Fila
var _bloco := Vector3i(-1, -1, -1)
var _dano := 0.0  # do bloco: 1 = quebrou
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

# Arma que machuca mais quem acabou de bater e ainda não se recompôs: quanto o dano se multiplica nele, agora.
static func guarda_aberta(id: StringName, bicho: Animal) -> float:
	return Dados.item(id).get("guarda_aberta", 1.0) if bicho.ataque.fase == Ataque.Fase.DESCANSA else 1.0

static func alcance_em_bicho(id: StringName) -> float:
	return Dados.item(id).get("alcance", 2.3)

# Espada só fere bicho e corta mato: no resto faz barulho e não tira nada.
static func so_luta(id: StringName) -> bool:
	return Dados.item(id).get("tool", "") == "sword"

func _golpear_bloco(p: Vector3i, face: Vector3i, item: StringName) -> String:
	var id := mundo.bloco(p)
	var dele := quebra(id)
	if not Mundo.dentro(p) or dele.is_empty():
		return ""
	if mundo.selado(p):
		return Selo.negar(mundo, p, face)
	var meio := Vector3(p) + Vector3.ONE * 0.5
	if so_luta(item):
		Lascas.do_bloco(mundo, id, meio + Vector3(face) * 0.52, Vector3(face), false)
		Sons.golpe(_som(id), meio, false)
		return ""
	var em_cima: Variant = mundo.ocupados.get(p + Vector3i.UP)
	if em_cima != null and not (em_cima is Estrutura and em_cima.giro >= 4):  # tocha de parede não atrapalha
		return "Tem coisa em cima"
	var golpes := Regua.golpes(dele[0], item)
	if golpes == 0:
		Lascas.faisca(mundo, meio + Vector3(face) * 0.52, Vector3(face))
		Sons.tocar("resvala", meio)
		return Regua.precisa(dele[0])
	if p != _bloco or Jogo.tempo - _ultimo >= RECUPERA_S:
		_dano = 0.0
	_bloco = p
	_ultimo = Jogo.tempo
	_dano += 1.0 / golpes
	var quebrou := _dano > 0.999
	Lascas.do_bloco(mundo, id, meio + Vector3(face) * (0.35 if quebrou else 0.52), Vector3(face), quebrou)
	Sons.golpe(_som(id), meio, quebrou, golpes, _dano)
	if quebrou:
		_dano = 0.0
		if not Jogo.mando:  # quem tira o bloco é quem hospeda
			return ""
		mundo.definir_bloco(p, Mundo.Bloco.AR)
		if dele[2] > 0:
			Jogo.drops.soltar(dele[1], dele[2], Vector3(p) + Vector3(0.5, 0.3, 0.5))
			Eventos.extraiu.emit(dele[1])
	return ""

static func _som(id: int) -> String:
	id = Formas.material(id)
	if id in [Mundo.Bloco.TABUA, Mundo.Bloco.LISA, Mundo.Bloco.TRONCO]:
		return "madeira"
	var macio := id <= Mundo.Bloco.TERRA or id in [Mundo.Bloco.NEVE, Mundo.Bloco.LAMA, Mundo.Bloco.AREIA, Mundo.Bloco.TERRA_VERMELHA]
	return "pedra" if id in [Mundo.Bloco.PEDRA, Mundo.Bloco.RUINA, Mundo.Bloco.TIJOLO, Mundo.Bloco.BARRO, Mundo.Bloco.AZULEJO, Mundo.Bloco.CARVAO] else ("terra" if macio else "metal")

# 1 = inteiro, 0 = quebrou. Pra barrinha na tela.
func vida_restante(alvo: Dictionary) -> float:
	if alvo.is_empty():
		return 1.0
	if alvo.has("bicho"):
		return alvo["bicho"].vida / alvo["bicho"].vida_cheia()
	if alvo["objeto"] != null:
		return (alvo["objeto"] as ObjetoMundo).vida_restante()
	if alvo["bloco"] != _bloco or _dano == 0.0 or Jogo.tempo - _ultimo >= RECUPERA_S:
		return 1.0
	return 1.0 - _dano

# O bloco que está apanhando, e quanto já foi, de 0 a 1.
func rachando() -> Vector3i:
	return _bloco

func rachado() -> float:
	return _dano if Jogo.tempo - _ultimo < RECUPERA_S else 0.0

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
		"item": item, "quem": autor, "giro": Formas.escolher(SOLTOS[item], alvo, autor.raio) if SOLTOS.has(item) else (Jogo.construcao.giro if Jogo.construcao != null else 0)
	}, _aplicar_pedido)

# Mais um na fila, encostado no último e do mesmo jeito.
func por_na_fila(ultimo: Vector3i, rumo: Vector3i, item: StringName, jeito: int, autor: Jogador) -> String:
	return Pedidos.aplicar({"tipo": &"colocar", "celula": ultimo, "face": rumo, "item": item, "quem": autor, "giro": jeito, "na_fila": true}, _aplicar_pedido)

# Onde o bloco cai e com que número, mirando em `mirado` pela face: {p, bloco}. A sombra e quem coloca perguntam aqui.
func destino(mirado: Vector3i, face: Vector3i, item: StringName, jeito: int, na_fila := false) -> Dictionary:
	var p := mirado + face
	var bloco: int = SOLTOS[item]
	if bloco == Formas.TELHA:
		return {"p": p if na_fila else Telhas.proxima(mundo, mirado, face, jeito), "bloco": bloco}
	if bloco == Formas.JANELA:
		return {"p": p, "bloco": bloco + (Vidraca.rua(mundo, p, jeito) if not na_fila or Formas.base(mundo.bloco(mirado)) != bloco else mundo.bloco(mirado) - bloco)}
	if bloco == Formas.VIGA:  # sai da face em que se clica; no chão e no teto, vai pra onde se olha
		return {"p": p, "bloco": mundo.bloco(mirado) if na_fila and Formas.base(mundo.bloco(mirado)) == bloco else bloco + int(face.z != 0 or face.y != 0 and jeito >= 2)}
	if Formas.base(jeito) == bloco:
		bloco = jeito
	var ja := mundo.bloco(mirado)
	if not na_fila and Cortes.juntar(ja, bloco) != Mundo.Bloco.AR and Cortes.completa(ja, face):  # o meio bloco completa o que está na mira
		p = mirado
	var inteiro := Cortes.juntar(mundo.bloco(p), bloco)
	return {"p": p, "bloco": inteiro if inteiro != Mundo.Bloco.AR else bloco}

# "" = cabe.
func cabe(p: Vector3i, bloco: int, autor: Jogador) -> String:
	var completa := mundo.solido(p) and mundo.bloco(p) >= Formas.CORTE and Cortes.material(mundo.bloco(p)) == bloco
	if not Mundo.dentro(p) or mundo.solido(p) and not completa or mundo.ocupados.has(p):
		return "Não cabe aqui"
	if mundo.selado(p):
		return Selo.AVISO
	if autor.ocupa(p):
		return "Você está em cima"
	for pessoa: Pessoa in Jogo.pessoas:
		if is_instance_valid(pessoa) and pessoa.ocupa(p):
			return "Tem alguém em cima"
	return ""

# com = o que bateu: tem bicho que sente mais uma coisa que outra (`Animal.sofre`).
# O golpe e a flecha chegam no bicho por aqui: o número na tela, e a dor. Na casca do chefe, nem um nem outro.
static func acertar(bicho: Animal, dano: float, de: Vector3, forca: float, cansado: bool, autor: Jogador, com: StringName, flecha := false) -> void:
	if bicho.resvala(de):
		return
	dano *= bicho.sofre(com) * (Armadura.bate(autor.inventario) if autor != null else 1.0)
	if bicho.sofre(com) < 1.0:
		bicho.so_arranhou(de)
	var morde := autor.acessorios.presas(bicho) if autor != null else 1.0
	dano *= morde
	if autor == Jogo.jogador:
		Eventos.acertou.emit(bicho, dano, maxf(forca, morde), cansado)  # o número sai dourado
	if flecha:
		bicho.flechado(dano, de, forca)
	else:
		if autor != null:
			autor.brasa.pegou(com, bicho)
		bicho.apanhar(dano, de, forca)

func _aplicar_pedido(pedido: Dictionary) -> String:
	var item: StringName = pedido["item"]
	var autor: Jogador = pedido["quem"]
	if pedido["tipo"] == &"golpear":
		var alvo: Dictionary = pedido["alvo"]
		if alvo.has("bicho"):
			var cansado := autor.estamina < SEM_FOLEGO
			var forca: float = pedido["forca"]
			var dano := dano_em_bicho(item) * forca * (0.5 if cansado else 1.0) * guarda_aberta(item, alvo["bicho"]) * autor.brasa.quanto(item)
			acertar(alvo["bicho"], dano, autor.golpe.de_onde(), forca, cansado, autor, item)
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
	var problema := _colocar(celula, item, autor, pedido["giro"], face, pedido.get("na_fila", false))
	if problema == "" and SOLTOS.has(item):
		pedido["previu"] = posto
	return problema

func _erguer(item: StringName, p: Vector3i, dir: int, autor: Jogador) -> String:
	var problema: String = Jogo.construcao.pode_colocar(item, p, dir)
	if problema == Selo.AVISO:
		return Selo.negar(mundo, p + Vector3i.DOWN, Vector3i.UP)
	if problema == "" and autor.inventario.remover(item, 1):
		if not Jogo.mando:  # ela aparece quando quem hospeda erguer
			Sons.tocar("colocar", Vector3(p) + Vector3.ONE * 0.5)
			return ""
		Jogo.construcao.colocar(item, p, dir)
		if item == &"portal" and autor == Jogo.jogador:
			Eventos.portal_aberto.emit(Jogo.construcao.em(p), true)
	return problema

func _plantar(p: Vector3i, item: StringName, autor: Jogador, face: Vector3i) -> String:
	var problema: String = Jogo.pomar.pode_plantar(item, p) if face == Vector3i.UP else "Só dá pra plantar na terra"
	if problema == "" and autor.inventario.remover(item, 1):
		if not Jogo.mando:
			Sons.tocar("golpe_terra", Vector3(p) + Vector3(0.5, 0, 0.5))
			return ""
		Jogo.pomar.plantar(item, p)
	return problema

func _colocar(mirado: Vector3i, item: StringName, autor: Jogador, giro: int, face: Vector3i, na_fila: bool) -> String:
	var p := mirado + face
	if Pomar.MUDAS.has(item):
		return _plantar(p, item, autor, face)
	var construir := Construcao.conhece(item)
	if not SOLTOS.has(item) and not construir:
		return ""
	if construir:
		var onde: Dictionary = Jogo.construcao.encaixe(item, p, giro, autor.corpo.position, face)
		return _erguer(item, onde["p"], onde["dir"], autor)
	var onde := destino(mirado, face, item, giro, na_fila)
	var problema := cabe(onde["p"], onde["bloco"], autor)
	if problema != "":
		return problema if problema != Selo.AVISO else Selo.negar(mundo, mirado, face)
	if autor.inventario.remover(item, 1):
		posto = onde["p"]
		jeito_posto = giro
		mirado_posto = mirado if onde["bloco"] == Formas.TELHA and posto != p else posto
		mundo.definir_bloco(posto, onde["bloco"])
		Sons.tocar("colocar", Vector3(posto) + Vector3.ONE * 0.5)
		if item not in [&"terra", &"barro"] and Jogo.mando:
			Eventos.fez.emit("ergueu", 1)
			var parte := Formas.parte(SOLTOS[item])
			if parte != "":
				Eventos.fez.emit("ergueu:" + parte, 1)
	return ""

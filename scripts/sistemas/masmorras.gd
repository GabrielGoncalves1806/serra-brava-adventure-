extends Node3D
class_name Masmorras
# As dungeons do mundo. Quem põe uma nova chama `por`; as que já existem voltam do save, com a mesma planta, no mesmo lugar.
# Sem nenhuma, não entra no save: a partida grava igual a antes de elas existirem.

const OUTRAS_PLANTAS := 6
const PAREDE := 4           # blocos de parede que se vê, de cima
const CAMERA_ATE := 7.0     # m acima do corte: mais que isto já pode ter caverna, rio ou chão, e nada deles some

var lista: Array[Masmorra] = []
var tentou := {}            # id -> em quantas partidas abertas ela não achou lugar: ver Berco
var _mundo: Mundo

func montar(mundo: Mundo) -> void:
	_mundo = mundo
	mundo.selo = selado

# Uma nova, no melhor lugar deste pedaço do mundo. Se a planta não couber, tenta outras. nota: ver Lote.achar. null = não coube em lugar nenhum.
func nova(id: String, janela: Rect2i, nota: Callable, basta := -INF) -> Masmorra:
	var onde := procurar(id, janela, nota, basta)
	return por(onde[0], onde[1]) if not onde.is_empty() else null

# [planta, lugar], sem pôr nada; [] = não coube. basta = a nota com que já se dá por contente: abaixo dela olha as outras plantas também, e fica com a melhor.
func procurar(id: String, janela: Rect2i, nota: Callable, basta := -INF) -> Array:
	return achar_em(lote(janela), id, Jogo.semente, nota, basta)

# O mesmo, num terreno já olhado. Não toca no jogo: serve fora da linha principal. pressa = fica com o primeiro lugar que tirar `basta`, sem olhar se tem melhor.
static func achar_em(terreno: Lote, id: String, semente: int, nota: Callable, basta := -INF, pressa := false) -> Array:
	if Dados.masmorra(id).has("cresce"):
		return Raizame.achar(terreno, id, semente, nota)
	var melhor := []
	for vez in OUTRAS_PLANTAS * 2:
		if vez == OUTRAS_PLANTAS:  # não coube nenhuma: aceita árvore do lado da boca
			if not melhor.is_empty():
				break
			terreno.boca = Lote.BOCA_JUSTA
		var planta := Planta.gerar(id, semente, vez)
		var lugar := terreno.achar(planta, nota, basta if pressa else INF)
		if not lugar.is_empty() and (melhor.is_empty() or nota.call(lugar) > nota.call(melhor[1])):
			melhor = [planta, lugar]
		if not melhor.is_empty() and nota.call(melhor[1]) >= basta:
			break
	return melhor

# Uma nova, em lugar que o Lote achou. Refaz o desenho do chão em volta.
func por(planta: Planta, lugar: Dictionary) -> Masmorra:
	var m := _acrescentar(planta, lugar)
	_mundo.recarregado.emit()
	return m

func _acrescentar(planta: Planta, lugar: Dictionary, pronta: Array[Dictionary] = []) -> Masmorra:
	var m := Masmorra.new()
	m.montar(_mundo, planta, lugar)
	if not pronta.is_empty() or _tem_terra(m):
		m.assentar(pronta)
	lista.append(m)
	add_child(m)
	add_to_group("persistente")
	return m

# Este pedaço do mundo, sem o que é de alguém: bloco mexido, construção, planta, corpo, coisa no chão, barco, gente. Nem as outras dungeons e o covil.
func lote(janela: Rect2i) -> Lote:
	var l := Lote.new(_mundo, janela)
	for p in de_alguem(janela):
		l.proibir(p)
	return l

# As células que não se pode cobrir nem cavar, deste pedaço do mundo e da beirada dele.
func de_alguem(janela: Rect2i) -> Array[Vector3i]:
	var tudo: Array[Vector3i] = []
	for i: int in _mundo.diferencas:
		tudo.append(Mundo.lugar(i))
	for e: Estrutura in Jogo.construcao.todas() if Jogo.construcao != null else []:
		tudo.append_array(e.celulas())
	var pontos: Array[Vector3] = []
	for quem: Pessoa in Jogo.pessoas:
		pontos.append(quem.corpo.position)
	for no: Node3D in (Jogo.caidos.lista if Jogo.caidos != null else []) + (Jogo.barcos.lista if Jogo.barcos != null else []) + (Jogo.drops.get_children() if Jogo.drops != null else []):
		pontos.append(no.position)
	if Jogo.covil != null and Jogo.covil.lugar != Vector3.INF:
		pontos.append(Jogo.covil.lugar)
	for p in pontos:
		tudo.append(Vector3i(p.floor()))
	for pe: Array in Jogo.pomar.salvar().get("lista", []) if Jogo.pomar != null else []:
		tudo.append(Vector3i(int(pe[1]) + Mundo.MEIO, int(pe[2]), int(pe[3]) + Mundo.MEIO))
	for m in lista:
		tudo.append_array(enchendo(m.caixa))
	var perto := janela.grow(Lote.LONGE_DA_BOCA)
	return tudo.filter(func(p: Vector3i) -> bool: return perto.has_point(Vector2i(p.x, p.z)))

# Pontos que, proibidos, guardam a caixa inteira de uma dungeon.
static func enchendo(caixa: AABB) -> Array[Vector3i]:
	var pontos: Array[Vector3i] = []
	var c := caixa.grow(Lote.FOLGA)
	for x in range(int(c.position.x), int(c.end.x), Lote.FOLGA):
		for z in range(int(c.position.z), int(c.end.z), Lote.FOLGA):
			for y in range(int(c.position.y), int(c.end.y), Lote.FOLGA):
				pontos.append(Vector3i(x, y, z))
	return pontos

# A que é dona desta célula, ou null.
func em(p: Vector3i) -> Masmorra:
	for m in lista:
		if m.dela(p):
			return m
	return null

# Quem desmaia lá dentro acorda na sala da entrada, que não tem inimigo: {onde, aviso}, ou {} se não estava numa. As portas e as chaves continuam como estavam.
func onde_acordar(quem: Pessoa) -> Dictionary:
	for m in lista:
		if m.vivas != null and not m.em_volta(quem.corpo.position + Vector3.UP * 0.5).is_empty():
			return {"onde": Trilha.meio(m.no_mundo(m.planta.acorda())), "aviso": "Você desmaiou e acordou na entrada: " + String(m.dados()["nome"])}
	return {}

# Na visão de cima, dentro de uma sala: y daqui pra cima a pedra some da tela, e a câmera sobe livre até CAMERA_ATE. INF = não corta.
func teto_de_cima() -> float:
	var j := Jogo.jogador
	if j == null or j.camera_rig == null or j.camera_rig.modo != CameraRig.Modo.CIMA:
		return INF
	for m in lista:
		var y := m.corte_em(j.corpo.position) if m.vivas != null else INF
		if y != INF:
			return y
	return INF

# Todo mundo nas salas de baixo da árvore ou da geleira, com a casca ainda inteira? A mata, o mato e o horizonte têm rocha no meio, e não se desenham: eram mais da metade do quadro.
# O chão de cima fica: o teto das salas é do mesmo desenho, e é ele que não deixa o sol entrar.
func no_fundo() -> bool:
	var j := Jogo.jogador
	return j != null and j.camera_rig != null and lista.any(func(m: Masmorra) -> bool:
		return m.vivas != null and m.planta.livre and Jogo.pessoas.all(func(p: Pessoa) -> bool: return is_instance_valid(p) and m.no_fundo(p.corpo.position + Vector3.UP * 0.5)) \
				and m.sala_em(j.camera_rig.camera.global_position) != Planta.ENTRADA and not m.furada())

# A ilha dela já foi levantada?
func _tem_terra(m: Masmorra) -> bool:
	var id: String = Ilhas.em(Vector3(m.canto)).get("id", "")
	return id in ["", "casa"] or Jogo.arquipelago == null or Jogo.arquipelago.prontas.has(id)

# Já se sabe onde vão as que faltam numa ilha que ainda não chegou: elas entram no save, e esperam por ela.
func marcar(ilha: Ilha) -> void:
	for feita in ilha.dungeons:
		if not lista.any(func(m: Masmorra) -> bool: return m.canto == feita["lugar"]["canto"]):
			_acrescentar(feita["planta"], feita["lugar"])
	for id: String in ilha.sem_lugar:
		nao_coube(id)

# Chegou uma ilha: as dungeons de lá vão junto. As que o Berco.construir já deixou de pé só ganham o que têm dentro.
func somar(ilha: Ilha) -> void:
	for feita in ilha.dungeons:
		_mundo.abrir_colunas(feita["abertas"])
		var k := lista.find_custom(func(m: Masmorra) -> bool: return m.canto == feita["lugar"]["canto"])
		if k >= 0:
			lista[k].assentar(feita["pecas"])
		else:
			_acrescentar(feita["planta"], feita["lugar"], feita["pecas"])
	for id: String in ilha.sem_lugar:
		nao_coube(id)
	for m in lista:
		if m.pecas.is_empty() and _tem_terra(m):
			m.assentar()

func selado(p: Vector3i) -> bool:
	var m := em(p)
	return m != null and m.selada(p)

# Antes de o mundo abrir a partida: a pedra delas faz parte da ilha, e o que mudou nela vem por cima.
func preparar(sistemas: Dictionary) -> void:
	tentou = sistemas.get("masmorras", {}).get("tentou", {})
	if not tentou.is_empty():
		add_to_group("persistente")
	for d: Dictionary in sistemas.get("masmorras", {}).get("lista", []):
		var lugar := Masmorra.lugar_do_save(d)
		if not lista.any(func(m: Masmorra) -> bool: return m.canto == lugar["canto"]):
			_acrescentar(Planta.ler(d["planta"]), lugar)

func nao_coube(id: String) -> void:
	tentou[id] = tentou.get(id, 0) + 1
	add_to_group("persistente")

func id_save() -> StringName:
	return &"masmorras"

func salvar() -> Dictionary:
	var d := {"lista": lista.map(func(m: Masmorra) -> Dictionary: return m.salvar())}
	if not tentou.is_empty():
		d["tentou"] = tentou
	return d

func carregar(d: Dictionary) -> void:
	for m in lista:
		var dela := {}
		for s: Dictionary in d.get("lista", []):
			if Masmorra.lugar_do_save(s)["canto"] == m.canto:
				dela = s.get("estado", {})
		m.carregar(dela)

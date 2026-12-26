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
	var terreno := lote(janela)
	var melhor := []
	for vez in OUTRAS_PLANTAS * 2:
		if vez == OUTRAS_PLANTAS:  # não coube nenhuma: aceita árvore do lado da boca
			if not melhor.is_empty():
				break
			terreno.boca = Lote.BOCA_JUSTA
		var planta := Planta.gerar(id, Jogo.semente, vez)
		var lugar := terreno.achar(planta, nota)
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

func _acrescentar(planta: Planta, lugar: Dictionary) -> Masmorra:
	var m := Masmorra.new()
	m.montar(_mundo, planta, lugar)
	if _tem_terra(m):
		m.assentar()
	lista.append(m)
	add_child(m)
	add_to_group("persistente")
	return m

# Este pedaço do mundo, sem o que é de alguém: bloco mexido, construção, planta, corpo, coisa no chão, barco, gente. Nem as outras dungeons e o covil.
func lote(janela: Rect2i) -> Lote:
	var l := Lote.new(_mundo, janela)
	for i: int in _mundo.diferencas:
		l.proibir(Mundo.lugar(i))
	for e: Estrutura in Jogo.construcao.todas() if Jogo.construcao != null else []:
		for c in e.celulas():
			l.proibir(c)
	var pontos: Array[Vector3] = []
	for quem: Pessoa in Jogo.pessoas:
		pontos.append(quem.corpo.position)
	for no: Node3D in (Jogo.caidos.lista if Jogo.caidos != null else []) + (Jogo.barcos.lista if Jogo.barcos != null else []) + (Jogo.drops.get_children() if Jogo.drops != null else []):
		pontos.append(no.position)
	if Jogo.covil != null and Jogo.covil.lugar != Vector3.INF:
		pontos.append(Jogo.covil.lugar)
	for p in pontos:
		l.proibir(Vector3i(p.floor()))
	for pe: Array in Jogo.pomar.salvar().get("lista", []) if Jogo.pomar != null else []:
		l.proibir(Vector3i(int(pe[1]) + Mundo.MEIO, int(pe[2]), int(pe[3]) + Mundo.MEIO))
	for m in lista:
		var c := m.caixa.grow(Lote.FOLGA)
		for x in range(int(c.position.x), int(c.end.x), Lote.FOLGA):
			for z in range(int(c.position.z), int(c.end.z), Lote.FOLGA):
				for y in range(int(c.position.y), int(c.end.y), Lote.FOLGA):
					l.proibir(Vector3i(x, y, z))
	return l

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
			return {"onde": Trilha.meio(m.no_mundo(Alvenaria.pe_da_escada(m.planta) + Vector3i(0, 0, -6))), "aviso": "Você desmaiou e acordou na entrada: " + String(m.dados()["nome"])}
	return {}

# Na visão de cima, dentro de uma sala: y daqui pra cima a pedra some da tela, e a câmera sobe livre até CAMERA_ATE. INF = não corta.
func teto_de_cima() -> float:
	var j := Jogo.jogador
	if j == null or j.camera_rig == null or j.camera_rig.modo != CameraRig.Modo.CIMA:
		return INF
	for m in lista:
		if m.vivas != null and j.corpo.position.y < m.canto.y + PAREDE - 1 and not m.em_volta(j.corpo.position + Vector3.UP * 0.5).is_empty():
			return m.canto.y + PAREDE
	return INF

# A ilha dela já foi levantada?
func _tem_terra(m: Masmorra) -> bool:
	var id: String = Ilhas.em(Vector3(m.canto)).get("id", "")
	return id in ["", "casa"] or Jogo.arquipelago == null or Jogo.arquipelago.prontas.has(id)

# Chegou uma ilha: as dungeons de lá vão junto.
func somar(_ilha: Ilha) -> void:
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

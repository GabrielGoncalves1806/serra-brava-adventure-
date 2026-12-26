extends Node3D
class_name SalasVivas
# O que acontece dentro da dungeon: quem mora em cada sala, a grade que desce na briga, a chave que aparece depois, as tochas que se acendem.

const OLHA_A_CADA := 0.2
const TRANCAM := ["luta", "chefe"]
const CHAVE_A := 1.25        # m: pega-se passando

class Viva:
	var bichos: Array[Animal] = []
	var nasceram := false     # o bando já está aí, ou já caiu
	var presa := false        # a grade desceu
	var chave: MovelDeMasmorra

var masmorra: Masmorra
var estado: EstadoDaMasmorra
var salas: Array[Viva] = []
var portas: Dictionary = {}  # número -> PortaDeMasmorra
var moveis: Array[MovelDeMasmorra] = []
var altar: AltarDoChefe
var runas: Selo              # em cima dos vãos, enquanto a pedra está selada
var _mundo: Mundo
var _olha_em := 0.0

func montar(da: Masmorra, mundo: Mundo) -> void:
	masmorra = da
	estado = da.estado
	_mundo = mundo
	refazer()

# Tudo de novo, como o estado diz.
func refazer() -> void:
	for v in salas:
		_esvaziar(v)
	for no: ObjetoMundo in moveis + portas.values():
		no.arrancar()
	moveis.clear()
	portas.clear()
	salas.clear()
	for k in masmorra.planta.salas.size():
		salas.append(Viva.new())
	for k in masmorra.planta.portas.size():
		var vao := masmorra.planta.portas[k]
		var grade := tranca(vao.de) or tranca(vao.ate)
		if grade or vao.liga != Planta.Liga.ABERTA:
			var p := PortaDeMasmorra.new()
			p.por(masmorra, k, grade)
			_fincar(p)
			portas[k] = p
	var alavancas := {}
	for p in masmorra.pecas:
		match p["o_que"]:
			"T":
				moveis.append(_por("braseiro", p["onde"], p["sala"]))
			"B":
				if masmorra.planta.salas[p["sala"]].bau >= 0 or p["sala"] == Planta.CHEFE and estado.vitorias > 0:
					moveis.append(_por("arca", p["onde"], p["sala"]))
			"L":
				altar = AltarDoChefe.new()
				moveis.append(_por("altar", p["onde"], p["sala"], 0, altar))
			"A":
				moveis.append(_por("alavanca", p["onde"], p["sala"], alavancas.get(p["sala"], 0)))
				alavancas[p["sala"]] = alavancas.get(p["sala"], 0) + 1
	for k in salas.size():
		_mostrar_chave(k)
		_alumiar(k, false)
	if runas != null:
		runas.queue_free()
		runas = null
	if estado.selada():
		runas = Selo.dos_vaos(masmorra)
		add_child(runas)

func tranca(sala: int) -> bool:
	return masmorra.planta.salas[sala].tipo in TRANCAM

func _por(tipo: String, onde: Vector3i, sala: int, numero := 0, m := MovelDeMasmorra.new()) -> MovelDeMasmorra:
	m.masmorra = masmorra
	m.sala = sala
	m.numero = numero
	var pro_meio := masmorra.miolo(sala).get_center() - Vector3(onde)
	m.virado = atan2(signf(pro_meio.x), 0.0) if absf(pro_meio.x) > absf(pro_meio.z) else atan2(0.0, signf(pro_meio.z))
	m.configurar(tipo, onde)
	_fincar(m)
	return m

func _fincar(o: ObjetoMundo) -> void:
	add_child(o)
	o.fincar(_mundo)

func letra(qual: String, sala: int) -> Array:
	return masmorra.pecas.filter(func(p: Dictionary) -> bool: return p["o_que"] == qual and p["sala"] == sala).map(func(p: Dictionary) -> Vector3i: return p["onde"])

func _physics_process(dt: float) -> void:
	_olha_em -= dt
	if _olha_em > 0 or masmorra.pecas.is_empty():
		return
	_olha_em = OLHA_A_CADA
	olhar()

func _gente() -> Array:
	return Jogo.pessoas.filter(func(p: Pessoa) -> bool: return is_instance_valid(p) and p.corpo != null)

func olhar() -> void:
	var onde := {}   # sala -> quem está nela
	var acorda := {} # salas de quem está dentro, e as do lado delas
	var clareia := {} # as mesmas, sem as que estão atrás de porta fechada: a luz delas não se vê
	for quem: Pessoa in _gente():
		var p := quem.corpo.position + Vector3.UP * 0.5
		var sala := masmorra.sala_em(p)
		if sala >= 0:
			onde.get_or_add(sala, []).append(quem)
			estado.vistas[sala] = true
			_pegar_chave(sala, quem)
		for k: int in masmorra.em_volta(p):
			acorda[k] = true
			clareia[k] = true
			for porta: int in masmorra.planta.portas_de(k):
				var la := masmorra.planta.portas[porta].outra(k)
				acorda[la] = true
				if estado.aberta(porta):
					clareia[la] = true
	for k in salas.size():
		_alumiar(k, clareia.has(k))
		_cuidar(k, onde.get(k, []), acorda.has(k))

func _alumiar(sala: int, sim: bool) -> void:
	for m in moveis:
		if m.sala == sala and m.tipo == "braseiro":
			m.alumiar(sim)

# Quem mora aqui nasce quando alguém chega na sala do lado, e some quando todo mundo foi pra longe.
func _cuidar(k: int, dentro: Array, acordada: bool) -> void:
	var v := salas[k]
	if estado.feitas.has(k) or moradores(k).is_empty():
		return
	if k == Planta.CHEFE and estado.chamado and dentro.is_empty():
		estado.largar()
		_prender(k, false)
		_esvaziar(v)
	elif not acordada:
		_esvaziar(v)
	elif not v.nasceram and Jogo.fauna != null:
		_povoar(k)
	elif v.nasceram and v.bichos.is_empty():  # também quando caíram todos de fora, pela porta
		_fazer(k, dentro[0] if not dentro.is_empty() else _gente()[0])
	if tranca(k):
		_prender(k, not dentro.is_empty() and not v.bichos.is_empty())
	if k == Planta.CHEFE and v.presa:  # trancado com ele, não tem trégua
		for a in v.bichos:
			if a.atencao.fase < Atencao.Fase.BRAVO:
				a.atencao.ultimo = dentro[0].corpo.position
				a.atencao.enfurecer()

func _prender(k: int, sim: bool) -> void:
	var v := salas[k]
	if v.presa == sim:
		return
	var dela := masmorra.planta.portas_de(k).filter(func(p: int) -> bool: return portas.has(p))
	for p: int in dela:
		if not portas[p].prender(sim):  # alguém embaixo: nenhuma desce, e tenta de novo já já
			for outra: int in dela:
				portas[outra].prender(false)
			return
	v.presa = sim
	if sim:
		for a in v.bichos:
			if a.atencao != null:
				a.atencao.encarar()

# Espécie -> quantos. O chefe só acorda com a porta grande aberta.
func moradores(k: int) -> Dictionary:
	if k != Planta.CHEFE:
		return masmorra.planta.salas[k].inimigos
	var grande := masmorra.planta.portas_de(k)[0] as int
	return {"chefe_" + masmorra.planta.id: 1} if estado.aberta(grande) else {}

func _povoar(k: int) -> void:
	var v := salas[k]
	var m := masmorra.miolo(k)
	var vagas := letra("X" if k == Planta.CHEFE else "i", k)
	var bando := moradores(k)
	Jogo.fauna._bandos += 1
	v.nasceram = true
	for especie: String in bando:
		for n in bando[especie]:
			var a := Jogo.fauna.criar(especie, Trilha.meio(vagas[v.bichos.size() % vagas.size()]))
			a.bando = Jogo.fauna._bandos
			a.lider = v.bichos.is_empty()
			a.casa = m.get_center() * Vector3(1, 0, 1) + Vector3(0, m.position.y, 0)
			a.quintal = m.size.x / 2.0 - 1.0
			a.cerca = m
			a.morreu.connect(func(quem: Animal) -> void: v.bichos.erase(quem))
			v.bichos.append(a)

func _esvaziar(v: Viva) -> void:
	for a in v.bichos:
		Jogo.fauna.sumir(a)
	v.bichos.clear()
	v.nasceram = false

# O que tem no baú desta sala: {id: n}
func do_bau(sala: int) -> Dictionary:
	if sala == Planta.CHEFE:
		return masmorra.dados()["bau_do_chefe"]
	var todos: Array = masmorra.dados()["bau"]
	return todos[masmorra.planta.salas[sala].bau % todos.size()]

# Mexeram numa alavanca, ou abriram o baú.
func mexeram(sala: int, quem: Jogador) -> void:
	var todas := moveis.filter(func(m: MovelDeMasmorra) -> bool: return m.sala == sala and m.tipo == "alavanca")
	if not todas.is_empty() and todas.all(func(m: MovelDeMasmorra) -> bool: return m.usado()):
		_fazer(sala, quem)

# A sala está vencida: a grade sobe e o que ela guardava aparece.
func _fazer(k: int, quem: Pessoa) -> void:
	if estado.feitas.has(k):
		return
	estado.feitas[k] = true
	salas[k].nasceram = false
	_prender(k, false)
	_mostrar_chave(k)
	if k == Planta.CHEFE:
		_vencer(quem)
		return
	if quem == Jogo.jogador and quem != null:
		Sons.tocar("sala_feita")
		if masmorra.planta.salas[k].guarda != "":
			Eventos.aviso.emit("Uma chave apareceu" if masmorra.planta.salas[k].guarda == "chave" else "A chave mestra apareceu")

# Puseram o invocador no altar: ele vem na hora, e a grade desce.
func chamar(quem: Jogador) -> String:
	var problema := estado.chamar(quem.inventario)
	if problema == "":
		Sons.tocar("altar_chama", altar.position)
		olhar()
	return problema

# O chefe caiu. Na primeira vez o selo se desfaz, o que estava trancado se destranca, o altar acorda, e o baú dele aparece.
func _vencer(quem: Pessoa) -> void:
	estado.vencer()
	if estado.cai_o_raro(estado.vitorias, Jogo.semente):
		var raro: Dictionary = estado.altar()["raro"]
		for id: String in raro:
			Jogo.drops.soltar(StringName(id), int(raro[id]), Trilha.meio(letra("X", Planta.CHEFE)[0]) + Vector3.UP * 0.8)
			Eventos.aviso.emit("Coisa rara! O chefe deixou cair: " + Dados.nome(StringName(id)))
	if estado.vitorias > 1:
		Sons.tocar("sala_feita")
		return
	for p: PortaDeMasmorra in portas.values():
		p.set_process(true)
	if runas != null:
		runas.queue_free()
		runas = null
	for onde: Vector3i in letra("B", Planta.CHEFE):
		moveis.append(_por("arca", onde, Planta.CHEFE))
	Selo.cair(masmorra, quem.corpo.position if quem != null else masmorra.miolo(Planta.CHEFE).get_center())
	Eventos.aviso.emit("O selo se desfez. Tirando esta sala, a ruína agora é sua")

func _mostrar_chave(k: int) -> void:
	var guarda := masmorra.planta.salas[k].guarda
	if guarda == "" or estado.pegos.has(k) or not estado.feitas.has(k) or salas[k].chave != null:
		return
	salas[k].chave = _por(guarda, letra("C", k)[0], k)
	moveis.append(salas[k].chave)

func _pegar_chave(k: int, quem: Pessoa) -> void:
	var c := salas[k].chave
	if c == null or Fauna._distancia(c.position, quem.corpo.position) > CHAVE_A:
		return
	estado.pegos[k] = true
	moveis.erase(c)
	salas[k].chave = null
	c.arrancar()
	Sons.tocar("chave", c.position)
	if quem == Jogo.jogador:
		Eventos.aviso.emit("Chave mestra! Ela abre a porta grande" if c.tipo == "mestra" else "Você pegou uma chave")

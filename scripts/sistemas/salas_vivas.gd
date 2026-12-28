extends Node3D
class_name SalasVivas
# O que acontece dentro da dungeon: a grade que desce na briga, a chave que aparece depois, as tochas que se acendem.
# Quem põe as portas e os móveis é o Recheio; quem mora em cada sala é com o Moradores; descer e subir a grade, com as Grades.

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
var _a_vista := true         # as salas se desenham? Ver Recheio.desenhar
var _forradas := {}          # sala -> ForroDaSala: na mata, a raiz da parede dela, que só se desenha pra quem está nela ou do lado

func montar(da: Masmorra, mundo: Mundo) -> void:
	masmorra = da
	estado = da.estado
	_mundo = mundo

# Pela metade, ela ainda não anda: quem liga é o Masmorra.passar.
func _ready() -> void:
	set_physics_process(not masmorra.montando())

# Tudo de novo, como o estado diz.
func refazer() -> void:
	for passo in limpar():
		passo.call()

# Tira o que tem, e devolve os passos que põem tudo de volta: ver Masmorra.passar.
func limpar() -> Array[Callable]:
	for v in salas:
		Moradores.esvaziar(v)
	for no: ObjetoMundo in moveis + portas.values():
		no.arrancar()
	for no in get_children():
		if no.is_in_group(Recheio.TRILHO):
			no.queue_free()
	moveis.clear()
	portas.clear()
	salas.clear()
	_forradas.clear()
	for k in masmorra.planta.salas.size():
		salas.append(Viva.new())
	var passos := Recheio.passos(self)
	passos.append(_acabar)
	return passos

# As chaves, o fogo e as runas, com tudo no lugar.
func _acabar() -> void:
	_a_vista = true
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
	return masmorra.planta.salas[sala].tipo in masmorra.dados().get("trancam", TRANCAM)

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
		var sala := masmorra.sala_em(p) if masmorra.sala_em(p) >= 0 else Grades.no_recuo(self, p)
		if sala >= 0:
			onde.get_or_add(sala, []).append(quem)
			if sala == Planta.ENTRADA and not estado.vistas.has(sala) and quem == Jogo.jogador:
				Eventos.fez.emit("masmorra:" + masmorra.planta.id, 1)
			if Jogo.mando:
				estado.vistas[sala] = true
				_pegar_chave(sala, quem)
		for k: int in masmorra.em_volta(p):
			for q: int in [k] + masmorra.planta.a_vista(k):
				acorda[q] = true
				clareia[q] = true
			for porta: int in masmorra.planta.portas_de(k):
				var la := masmorra.planta.portas[porta].outra(k)
				acorda[la] = true
				if estado.aberta(porta):
					clareia[la] = true
	var perto := not acorda.is_empty() or Recheio.da_pra_ver(self, _gente())
	if perto != _a_vista:
		_a_vista = perto
		Recheio.desenhar(self, perto)
	if masmorra.tema() == "mata":
		EntradaDaArvore.esconder(self, _gente())
		for k: int in acorda:
			if not _forradas.has(k):
				_forradas[k] = RecheioDaMata.forrar(self, k)
				break  # uma por vez
		for k: int in _forradas:
			_forradas[k].visible = acorda.has(k)
	for k in salas.size():
		_alumiar(k, clareia.has(k))
		if Jogo.mando:
			_cuidar(k, onde.get(k, []), acorda.has(k))

func _alumiar(sala: int, sim: bool) -> void:
	for m in moveis:
		if m.sala == sala and m.tipo == "braseiro":
			m.alumiar(sim)

# Quem mora aqui nasce quando alguém chega na sala do lado, e some quando todo mundo foi pra longe.
func _cuidar(k: int, dentro: Array, acordada: bool) -> void:
	var v := salas[k]
	if Recheio.fecha(masmorra, k) and not estado.feitas.has(k):
		Grades.prender(self, k, true)
	var feita := estado.feitas.has(k)
	if k == Planta.CHEFE and feita and estado.vitorias > 0 and not dentro.is_empty() and Carregando.atual == null:  # abrindo a partida, a jornada ainda não chegou
		Trofeus.soltar_o_que_faltou(masmorra.planta.id, Trilha.meio(letra("X", k)[0]) + Vector3.UP)
	if Moradores.de(self, k).is_empty() or feita and not v.nasceram and not (acordada and dentro.is_empty() and Moradores.voltaram(self, k)):
		return
	if k == Planta.CHEFE and estado.chamado and dentro.is_empty():
		estado.largar()
		Grades.prender(self, k, false)
		Moradores.esvaziar(v)
	elif not acordada:
		Moradores.esvaziar(v)
	elif not v.nasceram and Jogo.fauna != null:
		Moradores.povoar(self, k)
	elif v.nasceram and v.bichos.is_empty() and feita:  # os que voltaram caíram de novo
		_esperar_de_novo(k)
	elif v.nasceram and v.bichos.is_empty():  # também quando caíram todos de fora, pela porta
		_fazer(k, dentro[0] if not dentro.is_empty() else _gente()[0])
	if tranca(k) and not feita:
		Grades.prender(self, k, not dentro.is_empty() and not v.bichos.is_empty())
	if k == Planta.CHEFE and v.presa:  # trancado com ele, não tem trégua
		for a in v.bichos:
			if a.atencao.fase < Atencao.Fase.BRAVO:
				a.atencao.ultimo = dentro[0].corpo.position
				a.atencao.enfurecer()

func _esperar_de_novo(k: int) -> void:
	salas[k].nasceram = false
	estado.limpas[k] = Jogo.tempo
	var deixa: Dictionary = masmorra.dados().get("de_volta", {})
	for id: String in deixa:
		Jogo.drops.soltar(StringName(id), int(deixa[id]), Trilha.meio(letra("C", k)[0]) + Vector3.UP * 0.6)

# O que tem no baú desta sala: {id: n}
func do_bau(sala: int) -> Dictionary:
	return Saque.do_bau(masmorra, sala, Jogo.semente)["tem"]

# Mexeram numa alavanca, ou abriram o baú.
func mexeram(sala: int, quem: Jogador) -> void:
	var todas := moveis.filter(func(m: MovelDeMasmorra) -> bool: return m.sala == sala and m.tipo == "alavanca")
	if not todas.is_empty() and todas.all(func(m: MovelDeMasmorra) -> bool: return m.usado()):
		_fazer(sala, quem)

# O enigma da sala se resolveu.
func fazer(sala: int) -> void:
	_fazer(sala, Jogo.jogador)

# A sala está vencida: a grade sobe e o que ela guardava aparece.
func _fazer(k: int, quem: Pessoa) -> void:
	if estado.feitas.has(k) or not Jogo.mando:
		return
	estado.feitas[k] = true
	salas[k].nasceram = false
	if tranca(k) and k != Planta.CHEFE and masmorra.dados().has("voltam_em"):
		estado.limpas[k] = Jogo.tempo
	Grades.prender(self, k, false)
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
		Eventos.fez.emit("revanche:" + masmorra.planta.id, 1)
		Eventos.fez.emit("revanche", 1)
		Sons.tocar("sala_feita")
		return
	for p: PortaDeMasmorra in portas.values():
		p.set_process(true)
	if runas != null:
		runas.queue_free()
		runas = null
	for onde: Vector3i in letra("B", Planta.CHEFE):
		Recheio.por(self, "arca", onde, Planta.CHEFE)
	Selo.cair(masmorra, quem.corpo.position if quem != null else masmorra.miolo(Planta.CHEFE).get_center())
	Eventos.aviso.emit("O selo se desfez. %s agora é sua, menos esta sala" % masmorra.dados()["nome"])

# Sala de passagem sem ninguém que guarda chave: ela está lá desde o começo, pra se ver de longe. O difícil é chegar.
func a_vista(k: int) -> bool:
	return masmorra.planta.salas[k].tipo == "passagem" and masmorra.planta.salas[k].inimigos.is_empty()

func _mostrar_chave(k: int) -> void:
	var guarda := masmorra.planta.salas[k].guarda
	if guarda == "" or estado.pegos.has(k) or not (estado.feitas.has(k) or a_vista(k)) or salas[k].chave != null:
		return
	salas[k].chave = Recheio.por(self, guarda, letra("C", k)[0], k)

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

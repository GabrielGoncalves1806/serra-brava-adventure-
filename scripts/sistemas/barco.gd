extends Node3D
class_name Barco
# Um barco a remo. A frente é +Z, como a do boneco. A posição é a do casco na linha da água; o balanço é só do desenho.

const TONA := Mundo.NIVEL_AGUA + MalhaChunk.ALTURA_AGUA
const RAIO := 0.85         # m do meio até onde ele encosta; a proa passa disto e sobe na praia
const RAPIDO := 7.6        # m/s: mais que correndo
const GANHA := 4.5         # m/s a cada segundo
const PERDE := 4.5
const VIRA := 2.4          # rad/s
const ASSENTO := Vector3(0, 0.12, -0.34)  # onde fica o pé do boneco
const DESCE_ATE := 4.2     # m: até onde se pula pra terra
const REMADA_S := 1.15

var giro := 0.0
var anda := 0.0            # m/s
var piloto: Jogador
var remada := 0.0          # voltas do remo
var remando := 0.0         # 0 = parado, 1 = remando
var da_pra_descer := false # tem terra perto? Quem olha é o _process, de vez em quando
var _olha_em := 0.0
var _mundo: Mundo
var _desenho := Node3D.new()
var _remos: Array[Node3D] = []

func montar(mundo: Mundo, onde: Vector2, virado: float) -> void:
	_mundo = mundo
	giro = virado
	position = Vector3(onde.x, TONA, onde.y)
	rotation.y = giro
	add_to_group("interagivel")
	add_child(_desenho)
	var casco := MeshInstance3D.new()
	casco.mesh = Estaleiro.casco()
	_desenho.add_child(casco)
	for lado: int in [1, -1]:
		var remo := MeshInstance3D.new()
		remo.mesh = Estaleiro.remo()
		remo.position = Vector3(lado * Estaleiro.FORQUETA.x, Estaleiro.FORQUETA.y, Estaleiro.FORQUETA.z)
		_desenho.add_child(remo)
		_remos.append(remo)
	_mexer_remos()

# Cabe na água, sem encostar em terra, pedra nem ponte?
static func cabe(mundo: Mundo, p: Vector2) -> bool:
	if p.x < Mundo.DE + 3 or p.y < Mundo.DE + 3 or p.x > Mundo.ATE - 3 or p.y > Mundo.ATE - 3:
		return false
	for k in 9:
		var q := p + (Vector2.from_angle(k * TAU / 8.0) * RAIO if k < 8 else Vector2.ZERO)
		var c := Vector3i(floori(q.x), Mundo.NIVEL_AGUA, floori(q.y))
		if mundo.bloco(c) != Mundo.Bloco.AGUA or mundo.barra(c) or mundo.barra(c + Vector3i.UP) or mundo.barra(c + Vector3i.UP * 2):
			return false
	return true

# pra = pra onde se quer ir, no mundo; ZERO = larga os remos.
func remar(pra: Vector3, dt: float) -> void:
	var quer := Vector2(pra.x, pra.z)
	remando = move_toward(remando, 1.0 if quer != Vector2.ZERO else 0.0, dt * 4.0)
	var meta := 0.0
	if quer != Vector2.ZERO:
		var falta := wrapf(atan2(quer.x, quer.y) - giro, -PI, PI)
		giro = wrapf(giro + clampf(falta, -VIRA * dt, VIRA * dt), -PI, PI)
		meta = RAPIDO * maxf(0.12, cos(falta)) * minf(1.0, quer.length())
		var antes := remada
		remada = fmod(remada + dt / REMADA_S, 1.0)
		if antes < 0.5 and remada >= 0.5:
			Sons.tocar("passo_agua", position)
	anda = move_toward(anda, meta, (GANHA if meta > anda else PERDE) * dt)
	var passo := Vector2(sin(giro), cos(giro)) * anda * dt
	var aqui := Vector2(position.x, position.z)
	var preso := not cabe(_mundo, aqui)  # puseram um bloco em cima da água: deixa sair
	for tenta: Vector2 in [passo, Vector2(passo.x, 0), Vector2(0, passo.y)]:
		if preso or cabe(_mundo, aqui + tenta):
			aqui += tenta
			if tenta != passo:
				anda = minf(anda, RAPIDO * 0.35)
			break
		if tenta == Vector2(0, passo.y):
			anda = 0.0
	position = Vector3(aqui.x, TONA, aqui.y)
	rotation.y = giro

func _physics_process(dt: float) -> void:
	if piloto == null and (anda > 0.0 or remando > 0.0):
		remar(Vector3.ZERO, dt)

func _process(dt: float) -> void:
	_olha_em -= dt
	if piloto != null and _olha_em <= 0.0:
		_olha_em = 0.25
		da_pra_descer = onde_descer() != null
	if piloto == null and position.distance_squared_to(Jogo.jogador.corpo.position if Jogo.jogador != null else position) > Barcos.FAZ_ONDA * Barcos.FAZ_ONDA:
		return
	_mundo.sombrear(self, position)
	var t := Jogo.tempo
	_desenho.position.y = 0.035 * sin(t * 1.3 + position.x * 0.9) + 0.02 * sin(remada * TAU) * remando
	_desenho.rotation = Vector3(0.022 * sin(t * 1.1 + position.z) - 0.012 * anda / RAPIDO, 0, 0.028 * sin(t * 0.9 + position.x))
	_mexer_remos()

# A pá entra na água na frente, puxa pra trás, sai e volta por cima.
func _mexer_remos() -> void:
	var volta := remada * TAU
	var varre := cos(volta) * 0.55 * remando
	var sobe := lerpf(0.10, 0.02 + sin(volta) * -0.20, remando)
	for k in 2:
		var lado := 1.0 if k == 0 else -1.0
		_remos[k].rotation = Vector3(0, (0.0 if k == 0 else PI) - lado * (varre + (1.0 - remando) * -0.75), sobe - 0.30)

# Onde a mão do lado k segura, contando do barco.
func punho(k: int) -> Vector3:
	return _desenho.transform * (_remos[k].transform * Vector3(-Estaleiro.CABO, 0, 0))

func caixa() -> AABB:
	return AABB(position + Vector3(-1.3, -0.1, -1.3), Vector3(2.6, 1.3, 2.6))

func assento() -> Vector3:
	return position + Basis(Vector3.UP, giro) * ASSENTO

func texto_acao() -> String:
	if piloto == null:
		return "Entrar no barco"
	return "Descer do barco"

func interagir(quem: Jogador) -> void:
	if piloto == null:
		quem.embarcar(self)
		if quem == Jogo.jogador:
			Eventos.fez.emit("navegou", 1)
	elif piloto == quem:
		var onde: Variant = onde_descer()
		if onde == null:
			Eventos.aviso.emit("Aqui é fundo. Chegue mais perto da terra pra descer")
		else:
			quem.desembarcar(onde)

# A célula em que dá pra ficar em pé mais perto, de preferência no seco. null = só tem água funda em volta.
func onde_descer() -> Variant:
	var melhor: Variant = null
	var menor := INF
	var aqui := Vector3i(floori(position.x), Mundo.NIVEL_AGUA, floori(position.z))
	for x in range(-5, 6):
		for z in range(-5, 6):
			var longe := Vector2(aqui.x + x + 0.5 - position.x, aqui.z + z + 0.5 - position.z).length()
			if longe > DESCE_ATE:
				continue
			for y in range(6, -1, -1):  # a costa costuma ser um barranco
				var c := aqui + Vector3i(x, y, z)
				if not _mundo.barra(c + Vector3i.DOWN) or _mundo.barra(c) or _mundo.barra(c + Vector3i.UP):
					continue
				var nota := longe + (0.0 if y > 0 else 8.0) + maxf(0.0, y - 1) * 0.6
				if nota < menor:
					menor = nota
					melhor = Vector3(c) + Vector3(0.5, 0, 0.5)
				break
	return melhor

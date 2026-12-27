extends MovelDeMasmorra
class_name ColunaDeGelo
# Segura o teto do ninho. Para golpe, flecha e gente, até o fogo do dragão pegar nela: aí ela derrete, e o gelo do teto cai. Se ele estiver perto, cai em cima dele.
# Passado um tempo o frio da geleira faz outra no mesmo lugar: ninguém fica sem coluna.

enum Fase { INTEIRA, DERRETE, CAI, SUMIDA, CRESCE }

const LADO := 2            # células
const ALTA := 5            # células que ela tapa; o desenho vai até o teto
const DERRETE_S := 0.85
const CAI_S := 0.42
const SUMIDA_S := 17.0
const CRESCE_S := 1.6
const PEGA := 7.5          # m, dela ao dragão, em que o teto o acerta
const GRUPO := &"coluna_de_gelo"

var fase := Fase.INTEIRA
var _p := 0.0
var _quem: Dragao
var _alvo := Vector3.ZERO
var _pedacos: Array[MeshInstance3D] = []

static func de_pe(mundo: Mundo) -> Array:
	return todas.filter(func(c: ColunaDeGelo) -> bool: return is_instance_valid(c) and c._mundo == mundo and c.fase == Fase.INTEIRA)

static var todas: Array[ColunaDeGelo] = []

func _enter_tree() -> void:
	add_to_group(GRUPO)

func meio() -> Vector3:
	return Vector3(celula) + Vector3(LADO / 2.0, 0, LADO / 2.0)

func celulas() -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	for x in LADO:
		for z in LADO:
			for y in ALTA:
				lista.append(celula + Vector3i(x, y, z))
	return lista

func tapa(_c: Vector3i) -> bool:
	return fase in [Fase.INTEIRA, Fase.DERRETE]

func fincar(mundo: Mundo) -> void:
	super(mundo)
	if not todas.has(self):
		todas.append(self)

func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_PREDELETE:
		todas.erase(self)

func _visual() -> void:
	super()
	var teto := masmorra.miolo(sala).size.y if masmorra != null else 9.0
	_corpo.mesh = _prisma(teto)
	_corpo.position = Vector3(0.5, 0, 0.5)
	_corpo.rotation.y = _ao_acaso()

func texto_acao() -> String:
	return ""

func _tem_vida() -> bool:
	return true

# Coluna de seis lados, mais larga em cima e embaixo, com lascas encostadas.
static func _prisma(teto: float) -> ArrayMesh:
	var m := Molde.new()
	var cores := ["#9fdcf0", "#b9ebf8", "#86cbe4", "#c9f2fc", "#93d4ec", "#aee4f5"]
	var aneis := [[0.0, 1.3], [0.7, 1.0], [teto * 0.45, 0.8], [teto - 1.2, 0.98], [teto, 1.45]]
	for a in aneis.size() - 1:
		for k in 6:
			var de := Vector2.from_angle(k * TAU / 6.0 + a * 0.12)
			var ate := Vector2.from_angle((k + 1) * TAU / 6.0 + a * 0.12)
			var de2 := Vector2.from_angle(k * TAU / 6.0 + (a + 1) * 0.12)
			var ate2 := Vector2.from_angle((k + 1) * TAU / 6.0 + (a + 1) * 0.12)
			var b := func(d: Vector2, qual: int) -> Vector3: return Vector3(d.x * aneis[qual][1], aneis[qual][0], d.y * aneis[qual][1])
			var cor := Color(cores[(k + a * 2) % 6])
			m.triangulo(b.call(ate, a), b.call(de, a), b.call(de2, a + 1), cor)
			m.triangulo(b.call(ate, a), b.call(de2, a + 1), b.call(ate2, a + 1), cor.darkened(0.04))
	for k in 5:
		var d := Vector2.from_angle(k * 1.35 + 0.4)
		_lasca(m, Vector3(d.x, 0, d.y) * 1.15, 1.0 + 0.45 * (k % 3), 0.32, Vector3(d.x, 0, d.y) * 0.25)
		_lasca(m, Vector3(d.y, teto, d.x) * Vector3(1.35, 1, 1.35), -1.1 - 0.5 * (k % 2), 0.34, Vector3(d.y, 0, d.x) * 0.1)
	return m.malha()

# Uma ponta de gelo de quatro lados; alto negativo = pendurada.
static func _lasca(m: Molde, pe: Vector3, alto: float, raio: float, tomba: Vector3) -> void:
	var ponta := pe + Vector3.UP * alto + tomba
	for k in 4:
		var a := pe + Vector3(cos(k * PI / 2.0), 0, sin(k * PI / 2.0)) * raio
		var b := pe + Vector3(cos((k + 1) * PI / 2.0), 0, sin((k + 1) * PI / 2.0)) * raio
		var cor := Color(["#c9f2fc", "#8fd2ea", "#74bcd8", "#aee4f5"][k])
		if alto > 0:
			m.triangulo(b, a, ponta, cor)
		else:
			m.triangulo(a, b, ponta, cor)

# ---------- derretendo, caindo e voltando ----------
func derreter(quem: Dragao) -> void:
	if fase != Fase.INTEIRA:
		return
	_quem = quem
	_ir(Fase.DERRETE)
	Sons.tocar("gelo_racha", meio() + Vector3.UP * 2.0)

func _ir(nova: Fase) -> void:
	fase = nova
	_p = 0.0

func _physics_process(dt: float) -> void:
	passar(dt)

func passar(dt: float) -> void:
	if fase == Fase.INTEIRA:
		return
	_p += dt / float({Fase.DERRETE: DERRETE_S, Fase.CAI: CAI_S, Fase.SUMIDA: SUMIDA_S, Fase.CRESCE: CRESCE_S}[fase])
	if _p >= 1.0:
		match fase:
			Fase.DERRETE: _soltar_o_teto()
			Fase.CAI: _bater_no_chao()
			Fase.SUMIDA:
				if _vazio():
					_ir(Fase.CRESCE)
				else:
					_p = 0.95  # tem gente em cima: espera sair
			Fase.CRESCE: _voltar()
	if is_inside_tree():
		_vestir()

# Sem tipo: enquanto ela derrete, ele pode ter sumido da sala.
func acertaria(quem: Variant) -> bool:
	return is_instance_valid(quem) and quem.vida > 0 and Vector2(quem.corpo.position.x - meio().x, quem.corpo.position.z - meio().z).length() < PEGA

func _soltar_o_teto() -> void:
	_alvo = _quem.corpo.position if acertaria(_quem) else meio()
	_ir(Fase.CAI)
	if is_inside_tree():
		_pendurar()

func _bater_no_chao() -> void:
	_ir(Fase.SUMIDA)
	Sons.tocar("gelo_cai", _alvo)
	for no in _pedacos:
		no.queue_free()
	_pedacos.clear()
	if is_inside_tree():
		for k in 7:
			var pra := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 7.0)
			Lascas.do_bloco(get_parent(), Mundo.Bloco.NEVE, _alvo + pra * 1.1 + Vector3.UP * (0.4 + 0.3 * (k % 3)), pra + Vector3.UP * 0.7, true)
	if acertaria(_quem) and _alvo != meio():
		_quem.soterrar()
	_quem = null

func _voltar() -> void:
	if _vazio():
		_ir(Fase.INTEIRA)
	else:
		_p = 0.9

func _vazio() -> bool:
	var longe := func(p: Vector3, raio: float) -> bool: return Vector2(p.x - meio().x, p.z - meio().z).length() > LADO / 2.0 + raio
	return Jogo.pessoas.all(func(q: Pessoa) -> bool: return not is_instance_valid(q) or q.corpo == null or longe.call(q.corpo.position, 0.8)) \
		and Jogo.fauna.bichos.all(func(a: Animal) -> bool: return not cercado(a) or longe.call(a.corpo.position, a.corpo.largura * 0.75))

func cercado(a: Animal) -> bool:
	return is_instance_valid(a) and absf(a.corpo.position.y - position.y) < ALTA

func _vestir() -> void:
	match fase:
		Fase.DERRETE:
			var treme := sin(_p * 90.0) * 0.05 * _p
			_corpo.position = Vector3(0.5 + treme, 0, 0.5 - treme)
			_corpo.scale = Vector3(1.0 - 0.45 * _p, 1.0, 1.0 - 0.45 * _p)
		Fase.CAI, Fase.SUMIDA:
			_corpo.visible = false
			for k in _pedacos.size():
				_pedacos[k].global_position.y = _alvo.y + lerpf(_pedacos[k].get_meta("de"), 0.4, _p * _p)
				_pedacos[k].rotation = Vector3(_p * (k - 3) * 0.4, k, _p * 0.5)
		Fase.CRESCE, Fase.INTEIRA:
			var u := 1.0 if fase == Fase.INTEIRA else smoothstep(0.0, 1.0, _p)
			_corpo.visible = true
			_corpo.position = Vector3(0.5, 0, 0.5)
			_corpo.scale = Vector3(lerpf(0.3, 1.0, u), maxf(u, 0.02), lerpf(0.3, 1.0, u))

# Os blocos de gelo que despencam em cima do alvo.
func _pendurar() -> void:
	var teto := masmorra.miolo(sala).size.y if masmorra != null else 9.0
	for k in 6:
		var no := MeshInstance3D.new()
		var m := Molde.new()
		var t := 0.7 + 0.35 * (k % 3)
		m.caixa(Vector3.ZERO, Vector3(t, t * 0.8, t * 1.1), Color(["#b9ebf8", "#8fd2ea", "#c9f2fc"][k % 3]), Basis(Vector3(1, 1, 0).normalized(), 0.5))
		_lasca(m, Vector3(0, -t * 0.3, 0), -t * 1.5, t * 0.5, Vector3.ZERO)
		no.mesh = m.malha()
		no.top_level = true
		var fora := Vector2.from_angle(k * 2.4) * (0.35 + 0.42 * k)
		add_child(no)
		no.global_position = Vector3(_alvo.x + fora.x, _alvo.y + teto - 1.0, _alvo.z + fora.y)
		no.set_meta("de", teto - 1.0 + 0.7 * (k % 3))
		_pedacos.append(no)

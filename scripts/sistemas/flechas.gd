extends Node3D
class_name Flechas
# As flechas soltas pelo arco: voam em curva até bater. A que finca vira um Drop fincado, que se pega chegando perto; a que pega num bicho vai com ele.

const RAPIDA := 40.0   # m/s, com a força toda
const PESO := 14.0     # m/s², pra baixo
const QUEBRA := 0.1    # das que batem, quantas se perdem
const FINCADAS := 12   # na cena; passou disto, a mais velha vai pro montinho da vizinha
const JUNTA_M := 12.0
const NO_BICHO := 4    # quantas aparecem em cada um
const ASSUSTA := 4.0   # m de onde ela bateu
const LEVE := 0.3      # empurrão, perto do da espada: com mais que isto o javali nunca chegava
const DURA_S := 8.0
const MEIA := 0.5      # da força, pra teia do Arco da rainha pegar
const OLHA := 0.25     # m entre uma olhada e outra se tem água

var quebra := QUEBRA
var sorte := RandomNumberGenerator.new()
var _mira := Mira.new()
var _no_ar: Array[Flecha] = []
var _presas: Dictionary = {}  # bicho -> ids das que ele leva

func montar(mundo: Mundo) -> void:
	_mira.mundo = mundo
	sorte.randomize()

static func velocidade(forca: float) -> float:
	return RAPIDA * forca

# Quantos metros ela anda, solta reta na altura do peito, até bater no chão.
static func reto(forca: float) -> float:
	return velocidade(forca) * sqrt(2.0 * 1.5 / PESO)

static func dano(id: StringName, forca: float) -> float:
	return maxf(0.5, snappedf(float(Dados.item(id).get("flecha", 0.0)) * forca, 0.5))

# Pra que lado soltar, pra ela passar por `ate` contando a queda. Longe demais pra essa força: o mais longe que dá.
static func mirar(de: Vector3, ate: Vector3, forca: float) -> Vector3:
	var falta := ate - de
	var plano := Vector3(falta.x, 0, falta.z)
	var d := plano.length()
	if d < 0.05:
		return falta.normalized()
	var v2 := pow(velocidade(forca), 2.0)
	var dentro := v2 * v2 - PESO * (PESO * d * d + 2.0 * falta.y * v2)
	var sobe := (v2 - sqrt(dentro)) / (PESO * d) if dentro >= 0 else 1.0
	return (plano / d + Vector3.UP * sobe).normalized()

func atirar(quem: Jogador, id: StringName, de: Vector3, dir: Vector3, forca: float) -> Flecha:
	var f := Flecha.new()
	f.configurar(id, quem, forca)
	f.position = de
	f.velocidade = dir.normalized() * velocidade(forca)
	f.apontar()
	add_child(f)
	_no_ar.append(f)
	return f

func voando() -> Array[Flecha]:
	return _no_ar

func _physics_process(dt: float) -> void:
	passo(dt)

func passo(dt: float) -> void:
	for f in _no_ar.duplicate():
		_andar(f, dt)

func _andar(f: Flecha, dt: float) -> void:
	var vai := f.velocidade * dt + Vector3.DOWN * PESO * dt * dt / 2.0
	var dir := vai.normalized()
	var quanto := vai.length()
	var alvo := _mira.raio(f.position, dir, quanto, true)
	if not alvo.is_empty():
		var bateu := _ponto(alvo, f.position, dir)
		if bateu <= quanto:
			quanto = bateu
		else:
			alvo = {}
	var visto := Jogo.fauna.no_raio(f.position, dir, quanto) if Jogo.fauna != null else {}
	if not visto.is_empty():
		quanto = visto["distancia"]
	if _molhou(f.position, dir, quanto):
		Sons.tocar("passo_agua", f.position)
		_tirar(f)
		return
	f.position += dir * quanto
	f.andou += quanto
	f.voa += dt
	if not visto.is_empty():
		_no_bicho(f, visto["bicho"], dir)
	elif not alvo.is_empty():
		_fincar(f, alvo, dir)
	else:
		f.velocidade += Vector3.DOWN * PESO * dt
		f.apontar()
		_mira.mundo.sombrear(f, f.position)
		if f.voa > DURA_S or f.position.y < 0.0 or not Mundo.dentro(Vector3i(f.position.floor())):
			_tirar(f)

# A quantos metros o raio encosta no que a mira achou.
static func _ponto(alvo: Dictionary, de: Vector3, dir: Vector3) -> float:
	if alvo.has("longe"):
		return alvo["longe"]
	var objeto: ObjetoMundo = alvo["objeto"]
	var caixa: AABB = alvo["caixa"] if alvo.has("caixa") else objeto.caixa() if objeto != null and not objeto is Peca else AABB(Vector3(alvo["bloco"]), Vector3.ONE)
	var ponto: Variant = caixa.intersects_ray(de, dir)
	return de.distance_to(ponto) if ponto != null else 0.0

func _molhou(de: Vector3, dir: Vector3, quanto: float) -> bool:
	for i in ceili(quanto / OLHA) + 1:
		if _mira.mundo.bloco(Vector3i((de + dir * minf(quanto, i * OLHA)).floor())) == Mundo.Bloco.AGUA:
			return true
	return false

func _tirar(f: Flecha) -> void:
	_no_ar.erase(f)
	f.queue_free()

func _quebrou(f: Flecha, dir: Vector3) -> bool:
	if sorte.randf() >= quebra:
		return false
	Lascas.do_objeto(_mira.mundo, "cerca", f.position, -dir, false)
	return true

func _no_bicho(f: Flecha, a: Animal, dir: Vector3) -> void:
	_tirar(f)
	if a.resvala(f.saiu):  # a casca do chefe: cai no pé dele, inteira
		Jogo.drops.soltar(f.id, 1, f.position - dir * 0.5)
		return
	if not _quebrou(f, dir):
		_prender(f, a, dir)
	Acoes.acertar(a, dano(f.id, f.forca) * (0.5 if f.cansado else 1.0), f.saiu, f.forca * LEVE, f.cansado, f.autor, f.id, true)
	var enrola: float = Dados.item(f.arco).get("enrola", 0.0)
	if enrola > 0.0 and a.vida > 0 and f.forca >= MEIA:
		a.enrolar(enrola * f.forca)
	if f.autor == Jogo.jogador and Jogo.progressao != null:
		Jogo.progressao.marcar("dica:arco")
		if a.vida <= 0:
			Eventos.fez.emit("flechou:" + a.especie, 1)

# Vai no corpo dele, até ele cair.
func _prender(f: Flecha, a: Animal, dir: Vector3) -> void:
	if not _presas.has(a):
		_presas[a] = []
		a.morreu.connect(_devolver)
		a.tree_exited.connect(func() -> void: _presas.erase(a))
	_presas[a].append(f.id)
	if _presas[a].size() <= NO_BICHO and a.is_inside_tree():
		var no := Node3D.new()
		no.add_child(Flecha.desenho(f.id))
		no.add_to_group("flecha_presa")
		var onde := _no_corpo(a, f.position, dir)
		(onde[0] as Node3D).add_child(no)
		no.global_transform = Transform3D(Flecha.virada(dir), onde[1] + dir * Flecha.CRAVA)

# A caixa dele é maior que o corpo: acha a peça em que a ponta encosta de verdade, e onde. [peça, ponto]
static func _no_corpo(a: Animal, de: Vector3, dir: Vector3) -> Array:
	var melhor := [a._modelo, de + dir * 0.2]
	if a._vivo != null:
		var volta := a.no_mundo().affine_inverse()
		var crava := a._vivo.onde_crava(volta * de, volta.basis * dir)
		return [crava[0], volta.affine_inverse() * (crava[1] as Vector3)] if not crava.is_empty() else melhor
	var pele := a.pele_dobrada()
	if pele != null:   # a malha dele está dobrada noutra pose: quem sabe onde a pele está é o esqueleto
		var volta := Transform3D(Basis.from_euler(a._modelo.rotation), a.position).affine_inverse()
		var bateu := pele.encostar(volta * de, volta.basis * dir)
		return [a._junta(bateu[0]), volta.affine_inverse() * (bateu[1] as Vector3)] if not bateu.is_empty() else melhor
	var perto := INF
	for peca: MeshInstance3D in a._partes.values():
		var ali := peca.global_transform.affine_inverse()
		var bateu := peca.mesh.generate_triangle_mesh().intersect_ray(ali * de, (ali.basis * dir).normalized()) if peca.visible and peca.mesh != null else {}
		if not bateu.is_empty():
			var ponto := peca.global_transform * (bateu["position"] as Vector3)
			if de.distance_to(ponto) < perto:
				perto = de.distance_to(ponto)
				melhor = [peca, ponto]
	return melhor

func _devolver(a: Animal) -> void:
	var quantas := {}
	for id: StringName in _presas.get(a, []):
		quantas[id] = quantas.get(id, 0) + 1
	_presas.erase(a)
	for id: StringName in quantas:
		Jogo.drops.soltar(id, quantas[id], a.corpo.position + Vector3(-0.3, 0.4, -0.2))
	for no in a._modelo.find_children("*", "Node3D", true, false):
		if no.is_in_group("flecha_presa"):
			no.queue_free()

func _fincar(f: Flecha, alvo: Dictionary, dir: Vector3) -> void:
	_tirar(f)
	var c: Vector3i = alvo["bloco"]
	var objeto: ObjetoMundo = alvo["objeto"]
	if objeto is MovelDeMasmorra and (objeto as MovelDeMasmorra).flechado(f.id):
		return
	if objeto != null:
		Lascas.do_objeto(_mira.mundo, objeto.tipo, f.position, -dir, false)
	else:
		Lascas.do_bloco(_mira.mundo, _mira.mundo.bloco(c), f.position, -dir, false)
	Sons.tocar("crava", f.position)
	for a in Jogo.fauna.bichos.duplicate() if Jogo.fauna != null else []:  # errou por pouco: ele ouve
		if a.corpo.position.distance_to(f.position) < ASSUSTA:
			a.ouvir_flecha(f.position, f.saiu)
	if _quebrou(f, dir):
		return
	if alvo.get("mexe", false):  # presa na pá, ela ficaria no ar quando a pá girasse
		Jogo.drops.soltar(f.id, 1, f.position - dir * 0.3)
		return
	_abrir_lugar()
	Jogo.drops.soltar(f.id, 1, f.position).fincar(dir, c)

func _abrir_lugar() -> void:
	var fincadas := Jogo.drops.lista().filter(func(d: Drop) -> bool: return d.fincado)
	if fincadas.size() < FINCADAS:
		return
	var velha: Drop = fincadas[0]  # estão na ordem em que caíram
	var perto := JUNTA_M
	var vizinha: Drop = null
	for d: Drop in Jogo.drops.lista():
		if d != velha and d.id == velha.id and d.position.distance_to(velha.position) < perto:
			perto = d.position.distance_to(velha.position)
			vizinha = d
	if vizinha == null:
		velha.soltar()
		return
	vizinha.n += velha.n
	velha.queue_free()

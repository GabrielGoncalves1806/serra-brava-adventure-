extends Animal
class_name Raposa
# Arisca: foge de quem chega perto. Mas tem um fraco por carne largada no chão: vem rente ao capim, abocanha uma e corre. Nunca mexe na mochila.
# Quem alcança ela leva a carne de volta: ela larga na hora.

const CARNES: Array[StringName] = [&"carne", &"assada"]
const FARO := 17.0          # m de que sente a carne
const LONGE_DE_GENTE := 3.6 # m: com alguém mais perto que isto da carne ela não vem
const ABOCANHA := 0.75
const LARGA := 2.6          # m: chegaram nela
const ESPREITA := 2.1       # m/s
const EM_PAZ := 17.0        # m de gente pra parar e comer
const COME_S := 5.0
const FOGE_S := 9.0
const DESCONFIADA_S := 45.0  # depois de comer, de largar ou de apanhar, sem pensar em carne
const PROCURA_S := 0.6

var na_boca: StringName = &""
var _mira: Drop
var _procura_em := 0.0
var _farta := 0.0
var _corre := 0.0
var _comendo := 0.0
var _mergulho := 0.0
var _peca: MeshInstance3D

func _decidir(dt: float) -> Vector3:
	_farta -= dt
	_corre -= dt
	_mergulho -= dt
	var pessoa := Jogo.mais_perto(corpo.position)
	var longe := _ate(pessoa.corpo.position).length() if pessoa != null else INF
	if na_boca != &"":
		return _com_a_carne(pessoa, longe, dt)
	if longe < MEDO or fauna.perigo_perto(self) != null:
		_mira = null
	elif _farta <= 0.0:
		_farejar(dt)
	if _mira != null:
		return _buscar()
	if estado == Estado.FOGE:
		jeito = ""
		_mergulho = 0.0
	elif jeito in ["espreita", "mergulha"] and _mergulho <= 0.0:
		jeito = ""
	if _mergulho > 0.0:
		return Vector3.ZERO if fauna.perigo_perto(self) == null else super(dt)
	return super(dt)

# À toa, de vez em quando caça rato no capim.
func _passear() -> Vector3:
	if _pensa_em <= 0 and fauna.sorte.randf() < 0.22:
		estado = Estado.ATENTO
		jeito = "mergulha"
		_mergulho = CorpoDeRaposa.MERGULHO_S
		_pensa_em = _mergulho
		return Vector3.ZERO
	return super()

func _farejar(dt: float) -> void:
	_procura_em -= dt
	if _mira != null and serve(_mira):
		return
	_mira = null
	if _procura_em > 0.0 or Jogo.drops == null:
		return
	_procura_em = PROCURA_S
	var perto := FARO
	for d in Jogo.drops.lista():
		if serve(d) and _ate(d.position).length() < perto:
			perto = _ate(d.position).length()
			_mira = d

# Carne no chão, ao alcance, e sem ninguém tomando conta.
func serve(d: Drop) -> bool:
	if not is_instance_valid(d) or d.is_queued_for_deletion() or not d.id in CARNES or d.fincado or _ate(d.position).length() > FARO or absf(d.position.y - corpo.position.y) > 3.0:
		return false
	var dono := Jogo.mais_perto(d.position)
	return dono == null or Fauna._distancia(dono.corpo.position, d.position) > LONGE_DE_GENTE

func _buscar() -> Vector3:
	if not serve(_mira):
		_mira = null
		jeito = ""
		return Vector3.ZERO
	estado = Estado.ANDA
	jeito = "espreita"
	var falta := _ate(_mira.position)
	if falta.length() > ABOCANHA:
		return falta.normalized() * ESPREITA
	_abocanhar(_mira)
	return Vector3.ZERO

func _abocanhar(d: Drop) -> void:
	na_boca = d.id
	d.n -= 1
	if d.n <= 0:
		d.queue_free()
	_mira = null
	_corre = FOGE_S
	_comendo = COME_S
	Sons.tocar("raposa", corpo.position)
	var perto := Jogo.mais_perto(corpo.position)
	if perto == Jogo.jogador and perto != null and _ate(perto.corpo.position).length() < 24.0:
		Eventos.aviso.emit("Uma raposa pegou %s do chão. Alcance ela, e ela larga" % Dados.nome(na_boca).to_lower())
	if is_inside_tree():
		_peca = MeshInstance3D.new()
		_peca.mesh = Modelos.item(na_boca)
		var caixa_dela := _peca.mesh.get_aabb()
		_peca.scale = Vector3.ONE * 0.26 / caixa_dela.get_longest_axis_size()
		_peca.position = Vector3(0, -0.02, 0.11) - caixa_dela.get_center() * _peca.scale
		_vivo.prender("mandibula").add_child(_peca)

func _com_a_carne(pessoa: Pessoa, longe: float, dt: float) -> Vector3:
	if longe < LARGA:
		largar()
		assustar(pessoa.corpo.position, false)
		return _longe_de(foge_de) * dados()["corrida"]
	if longe < EM_PAZ or _corre > 0.0 and pessoa != null:
		estado = Estado.FOGE
		jeito = "leva"
		foge_de = pessoa.corpo.position
		var torto := sin(Jogo.tempo * 1.3 + get_instance_id() % 7) * 0.55   # não corre em linha reta: dá pra cortar caminho
		return _longe_de(foge_de).rotated(Vector3.UP, torto) * dados()["corrida"]
	estado = Estado.ATENTO
	jeito = "come"
	_comendo -= dt
	if _comendo <= 0.0:
		_sem_carne()
		_pastar()
	return Vector3.ZERO

# Larga o que tem na boca, onde está.
func largar() -> void:
	if na_boca == &"":
		return
	if Jogo.drops != null:
		Jogo.drops.soltar(na_boca, 1, corpo.position + Vector3.UP * 0.4, 0.4)
	Sons.tocar("raposa", corpo.position, 1.2)
	_sem_carne()

func _sem_carne() -> void:
	na_boca = &""
	jeito = ""
	_farta = DESCONFIADA_S
	if _peca != null:
		_peca.queue_free()
		_peca = null

func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void:
	largar()
	_farta = DESCONFIADA_S
	_mira = null
	_mergulho = 0.0
	super(dano, de, forca, rende)

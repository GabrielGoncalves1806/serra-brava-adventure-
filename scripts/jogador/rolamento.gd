extends RefCounted
class_name Rolamento
# Rolar pra desviar: um aperto, uns 3 m, e no começo nada acerta. Só decide a velocidade; quem anda é o CorpoVoxel.

const DURA := 0.5
const ILESO_S := 0.3       # do começo
const SAI := 9.0           # m/s no começo
const CHEGA := 3.8         # e no fim
const CUSTO := 4.5         # de fôlego: o cheio paga três seguidos
const OFEGA_S := 0.5       # depois de rolar, o fôlego espera isto pra voltar
const ANTES_S := 0.15      # aperto antes da hora ainda vale
const BEIRADA := 2         # desce até tantos blocos; mais fundo que isto, para

var p := 1.0               # de 0 a 1; 1 = acabou
var dir := Vector3.ZERO    # pra onde vai, no plano
var de_costas := false     # estava parado: vai pra trás sem virar
var numero := 0            # muda a cada rolamento
var _pediu := 0.0
var _parado := INF         # s desde o último
var _quem: Jogador

func _init(quem: Jogador) -> void:
	_quem = quem

func ativo() -> bool:
	return p < 1.0

func ileso() -> bool:
	return ativo() and p * DURA < ILESO_S

func ofegante() -> bool:
	return ativo() or _parado < OFEGA_S

func custo() -> float:
	return CUSTO * _quem.status.da("luta") * _quem.status.males.rola() * Armadura.rola(_quem.inventario)

func pode() -> bool:
	return _quem.estamina >= custo() and not _quem.corpo.na_agua() and not _quem.teia.preso()

func parar() -> void:
	p = 1.0
	_pediu = 0.0

# Chamar a cada passo, antes de andar. anda = pra onde a pessoa está indo.
func ouvir(anda: Vector3, dt: float) -> void:
	_parado += dt
	_pediu -= dt
	if Input.is_action_just_pressed("rolar"):
		_pediu = ANTES_S
		if _quem.estamina < custo() and not ativo():
			_pediu = 0.0
			Eventos.aviso.emit("Sem fôlego pra rolar")
	if _pediu > 0 and not ativo() and _quem.corpo.no_chao and pode():
		_comecar(anda)

func _comecar(anda: Vector3) -> void:
	de_costas = anda == Vector3.ZERO
	dir = -_frente() if de_costas else anda
	p = 0.0
	numero += 1
	_pediu = 0.0
	_quem.estamina -= custo()
	_quem.golpe.parar()
	Sons.tocar("rolar", _quem.corpo.position)
	_poeira(-dir)

func _poeira(pra: Vector3) -> void:
	var pe := _quem.corpo.position + Vector3(0, 0.1, 0)
	Lascas.poeira(_quem.corpo.mundo, _quem.corpo.mundo.bloco(Vector3i(pe.floor()) + Vector3i.DOWN), pe, pra)

func _frente() -> Vector3:
	if _quem.camera_rig.modo == CameraRig.Modo.PRIMEIRA:
		return _quem.camera_rig.direcao(Vector2.UP)
	return Basis(Vector3.UP, _quem.boneco.rotation.y).z

# Um passo: a velocidade de agora, já sem o que cairia do barranco ou entraria num bicho.
func passo(dt: float) -> Vector3:
	p = minf(1.0, p + dt / DURA)
	if not ativo() and _quem.corpo.no_chao:
		_poeira(dir)
	_parado = 0.0
	if _quem.corpo.na_agua():
		parar()
		return Vector3.ZERO
	return _sem_cair(_sem_bicho(dir * lerpf(SAI, CHEGA, p), dt), dt)

func _sem_cair(v: Vector3, dt: float) -> Vector3:
	var aqui := _quem.corpo.position
	if not _apoia(aqui):
		return v
	for eixo: Vector3 in [Vector3(v.x, 0, 0), Vector3(0, 0, v.z)]:
		if eixo != Vector3.ZERO and not _apoia(aqui + eixo * dt + eixo.normalized() * 0.1):
			v -= eixo
	return v

func _apoia(onde: Vector3) -> bool:
	for y in BEIRADA + 1:
		if _quem.corpo.mundo.barra(Vector3i((onde + Vector3.DOWN * (y + 0.05)).floor())):
			return true
	return false

# Bicho na frente segura; de raspão, escorrega pelo lado. Quem já está em cima dele consegue sair.
func _sem_bicho(v: Vector3, dt: float) -> Vector3:
	if Jogo.fauna == null:
		return v
	var aqui := _quem.corpo.position
	for a in Jogo.fauna.bichos:
		var falta := a.corpo.position - aqui
		if falta.y > _quem.corpo.altura or falta.y < -a.corpo.altura:
			continue
		falta.y = 0.0
		var contra := v.dot(falta.normalized())
		if contra > 0 and falta.length() - contra * dt < (_quem.corpo.largura + a.corpo.largura) / 2.0:
			v -= falta.normalized() * contra
	return v

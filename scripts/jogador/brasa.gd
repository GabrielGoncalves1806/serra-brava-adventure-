extends RefCounted
class_name Brasa
# O calor da presa do dragão, a arma única da geleira. Cada golpe que pega em bicho esquenta; parou de acertar, esfria. Em brasa ela machuca mais e clareia. É calor, e não vai pro save.
# Vale pra toda arma com `esquenta` em data/itens.json: por quanto o dano se multiplica em brasa.

const POR_GOLPE := 0.25   # quatro seguidos
const ESPERA_S := 2.5     # sem acertar, começa a esfriar
const ESFRIA := 0.5       # por segundo
const APAGA := 0.5        # abaixo disto deixa de estar em brasa
const COR := Color("#ffa04a")
const QUENTE := {&"presa_em_brasa": "presa_quente"}  # o desenho dela em brasa

var calor := 0.0
var viva := false         # em brasa
var _parada := 0.0        # s desde o último que pegou
var _golpe := -1          # um golpe que pega três bichos esquenta uma vez só
var _arma: StringName = &""
var _quem: Jogador

func _init(quem: Jogador) -> void:
	_quem = quem

# Por quanto o dano desta arma se multiplica agora.
func quanto(arma: StringName) -> float:
	return Dados.item(arma).get("esquenta", 1.0) if viva and arma == _arma else 1.0

# Um golpe passou da casca de um bicho.
func pegou(arma: StringName, bicho: Animal) -> void:
	if not Dados.item(arma).has("esquenta"):
		return
	if viva:
		Lascas.faisca(_quem.corpo.mundo, bicho.corpo.position + Vector3.UP * bicho.corpo.altura * 0.6, bicho.corpo.position - _quem.corpo.position)
	if _golpe == _quem.golpe.numero and arma == _arma:
		return
	_golpe = _quem.golpe.numero
	_arma = arma
	_parada = 0.0
	calor = minf(1.0, calor + POR_GOLPE)
	if calor >= 1.0 and not viva:
		viva = true
		Sons.tocar("acende_lanterna", _quem.corpo.position + Vector3.UP)

func passar(dt: float) -> void:
	if calor <= 0.0:
		return
	_parada += dt
	if _parada > ESPERA_S:
		calor = maxf(0.0, calor - ESFRIA * dt)
	if _quem.mao() != _arma or _quem.corpo.na_agua():
		calor = 0.0
	if viva and calor < APAGA:
		viva = false
		Sons.tocar("apaga_lanterna", _quem.corpo.position + Vector3.UP)

# O desenho acompanha, na mão de quem se vê de fora e na da 1ª pessoa.
func pintar(no: MeshInstance3D) -> void:
	for id: StringName in QUENTE:
		var fria := Modelos.item(id)
		var quente := Modelos.malha(QUENTE[id])
		if no.mesh == (fria if viva else quente):
			no.mesh = quente if viva else fria

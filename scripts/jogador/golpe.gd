extends RefCounted
class_name Golpe
# O golpe de luta: levanta, a lâmina passa e volta. O dano só sai quando ela passa.

enum Jeito { DIREITA, ESQUERDA, CIMA, ESTOCADA, PANCADA, SOCO }

const SEQUENCIA := {"sword": [Jeito.DIREITA, Jeito.ESQUERDA, Jeito.CIMA], "spear": [Jeito.ESTOCADA], "": [Jeito.SOCO]}  # o resto é PANCADA
const PASSA := 0.36       # em que pedaço do golpe a lâmina passa
const RITMO := 0.42       # s, de quem não diz o seu em itens.json
const EMENDA_S := 0.45    # parou mais que isto, a sequência recomeça
const FORTE := 1.5        # o de cima: dano e empurrão
const LENTO := 1.4        # e quanto ele demora a mais
const ALTURA := 1.6       # diferença de chão entre os dois

var item: StringName = &""
var jeito := Jeito.SOCO
var dura := 0.0
var p := 1.0              # de 0 a 1; 1 = acabou
var mirado: Animal
var em_bicho := false     # começou mirando num
var _vez := 0
var _parado := INF        # s desde o último
var _trava := 0.0
var _saiu := true

func ativo() -> bool:
	return p < 1.0

func forte() -> bool:
	return jeito == Jeito.CIMA

func forca() -> float:
	return FORTE if forte() else 1.0

func comecar(arma: StringName, bicho: Animal) -> void:
	var dados := Dados.item(arma)
	var lista: Array = SEQUENCIA.get(dados.get("tool", ""), [Jeito.PANCADA])
	_vez = _vez + 1 if arma == item and _parado <= EMENDA_S else 0
	item = arma
	mirado = bicho
	em_bicho = bicho != null
	jeito = lista[_vez % lista.size()]
	dura = dados.get("ritmo", RITMO) * (LENTO if forte() else 1.0)
	p = 0.0
	_parado = 0.0
	_trava = 0.0
	_saiu = false

func parar() -> void:
	p = 1.0
	_parado = INF
	_saiu = true

# Acertou: a arma para um instante no corpo do bicho. Devolve quanto o próximo golpe atrasa.
func travar() -> float:
	_trava = 0.11 if forte() else 0.06
	return _trava

# true no passo em que a lâmina passa.
func andar(dt: float) -> bool:
	if not ativo():
		_parado += dt
		return false
	if _trava > 0:
		_trava -= dt
		return false
	p = minf(1.0, p + dt / dura)
	if _saiu or p < PASSA:
		return false
	_saiu = true
	return true

# Quem apanha: o mirado e, se a arma tem arco, todo mundo dentro dele que a parede não esconde.
func pegos(quem: Jogador) -> Array[Animal]:
	var lista: Array[Animal] = []
	if Jogo.fauna == null:
		return lista
	if not is_instance_valid(mirado):
		mirado = null
	var aqui := quem.corpo.position
	var arco := deg_to_rad(Dados.item(item).get("arco", 0.0)) / 2.0
	var rumo := quem.rumo_do_golpe()
	for a in Jogo.fauna.bichos:
		var falta := Vector3(a.corpo.position.x - aqui.x, 0, a.corpo.position.z - aqui.z)
		if falta.length() - a.corpo.largura / 2.0 > Acoes.alcance_em_bicho(item) or a.is_queued_for_deletion():
			continue
		var beirada := atan2(a.corpo.largura / 2.0, maxf(0.01, falta.length()))
		var no_arco := arco > 0 and rumo.angle_to(falta) <= arco + beirada and absf(a.corpo.position.y - aqui.y) <= ALTURA
		if a == mirado or no_arco and _livre(quem.corpo.mundo, aqui + Vector3.UP, a.caixa().get_center()):
			lista.append(a)
	return lista

func _livre(mundo: Mundo, de: Vector3, ate: Vector3) -> bool:
	for i in range(1, 8):
		if mundo.solido(Vector3i(de.lerp(ate, i / 8.0).floor())):
			return false
	return true

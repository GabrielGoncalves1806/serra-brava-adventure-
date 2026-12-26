extends RefCounted
class_name Arrumacao
# Em que coluna e em que fileira cada nó fica no desenho da aba dele. Sai sozinho do que cada um pede: nó novo em data/objetivos.json não precisa de lugar.
# A corrente mais comprida vai reta; cada desvio pega a fileira mais perto em que a linha dele não passa por cima de nó nem encosta na linha de outro.

const FILEIRAS := 3        # até aqui cabe na tela sem arrastar; mais que isso, só se precisar
const VIZINHO := 1.5       # custo de um desvio chegar encostado em quem não tem nada com ele

var _nos := {}             # id -> nó
var _coluna := {}
var _mae := {}             # id -> o nó de que ele sai
var _filhos := {}          # id -> os que saem dele, o de corrente mais comprida primeiro
var _fileira := {}
var _ocupado := {}         # Vector2i(coluna, fileira) -> id
var _desce := {}           # id -> Vector2i(primeira, última) fileira em que a linha que sai dele passa

static var _prontas := {}

static func da_aba(ramo: String) -> Dictionary:
	if not _prontas.has(ramo):
		_prontas[ramo] = Arrumacao.new().arrumar(Caminhos.do_ramo(ramo))
	return _prontas[ramo]

# id -> Vector2i(coluna, fileira), a partir de (0, 0), no alto à esquerda.
func arrumar(nos: Array) -> Dictionary:
	for n: Dictionary in nos:
		_nos[n["id"]] = n
		_filhos[n["id"]] = []
	for n: Dictionary in nos:
		_contar(n["id"])
	for id: String in _mae:
		_filhos[_mae[id]].append(id)
	for id: String in _filhos:
		var ordem: Array = _filhos[id].duplicate()  # o sort do Godot não respeita a ordem dos empates
		_filhos[id].sort_custom(func(a: String, b: String) -> bool:
			var falta := _corrente(a).size() - _corrente(b).size()
			return falta > 0 or falta == 0 and ordem.find(a) < ordem.find(b))
	for n: Dictionary in nos:
		if not _mae.has(n["id"]):
			_colocar(n["id"])
	var alto: int = _fileira.values().min() if not _fileira.is_empty() else 0
	var pronto := {}
	for n: Dictionary in nos:
		pronto[n["id"]] = Vector2i(_coluna[n["id"]], _fileira[n["id"]] - alto)
	return pronto

# A linha de um nó a outro, em colunas e fileiras: sai reto, vira no meio do caminho e chega reto.
static func linha(de: Vector2, ate: Vector2) -> PackedVector2Array:
	if de.y == ate.y:
		return PackedVector2Array([de, ate])
	return PackedVector2Array([de, Vector2(ate.x - 0.5, de.y), Vector2(ate.x - 0.5, ate.y), ate])

func _contar(id: String) -> int:
	if not _coluna.has(id):
		_coluna[id] = 0
		for antes: String in _nos[id]["pede"]:
			if _nos.has(antes) and _contar(antes) + 1 > _coluna[id]:
				_coluna[id] = _coluna[antes] + 1
				_mae[id] = antes
	return _coluna[id]

func _corrente(id: String) -> Array:
	var maior := []
	for f: String in _filhos[id]:
		var c := _corrente(f)
		if c.size() > maior.size():
			maior = c
	return [id] + maior

func _colocar(primeiro: String) -> void:
	var corrente := _corrente(primeiro)
	var perto: int = _fileira[_mae[primeiro]] if _mae.has(primeiro) else 0
	var melhor := 0
	var menor := INF
	for longe in _nos.size() + 1:
		for lado: int in [1, -1]:
			var custo := _custo(corrente, perto + longe * lado) + longe
			if custo < menor:
				menor = custo
				melhor = perto + longe * lado
	for i in corrente.size():
		_fileira[corrente[i]] = melhor
		_ocupado[Vector2i(_coluna[corrente[i]], melhor)] = corrente[i]
		if i < corrente.size() - 1:
			_desce[corrente[i]] = Vector2i(melhor, melhor)
	if _mae.has(primeiro):
		_desce[_mae[primeiro]] = _com(_mae[primeiro], melhor)
	corrente.reverse()  # quem desvia mais longe fica mais perto da corrente
	for id: String in corrente:
		for f: String in _filhos[id]:
			if not _fileira.has(f):
				_colocar(f)

# INF = ali não dá.
func _custo(corrente: Array, fileira: int) -> float:
	var custo := 0.0
	for i in corrente.size():
		var id: String = corrente[i]
		if _ocupado.has(Vector2i(_coluna[id], fileira)):
			return INF
		if i < corrente.size() - 1 and _bate(id, Vector2i(fileira, fileira)):
			return INF
	if _mae.has(corrente[0]):
		if _bate(_mae[corrente[0]], _com(_mae[corrente[0]], fileira)):
			return INF
		if _ocupado.has(Vector2i(_coluna[corrente[0]] - 1, fileira)):
			custo += VIZINHO
	var depois: String = _ocupado.get(Vector2i(_coluna[corrente[-1]] + 1, fileira), "")
	if depois != "" and _mae.has(depois):
		custo += VIZINHO
	var todas := _fileira.values() + [fileira]
	return custo + 2.0 * maxi(0, todas.max() - todas.min() + 1 - FILEIRAS)

func _com(mae: String, fileira: int) -> Vector2i:
	var ja: Vector2i = _desce.get(mae, Vector2i(_fileira[mae], _fileira[mae]))
	return Vector2i(mini(ja.x, fileira), maxi(ja.y, fileira))

# A linha que sai deste encosta na de outro nó da mesma coluna?
func _bate(id: String, passa: Vector2i) -> bool:
	return _desce.keys().any(func(outro: String) -> bool:
		return outro != id and _coluna[outro] == _coluna[id] and _desce[outro].x <= passa.y and passa.x <= _desce[outro].y)

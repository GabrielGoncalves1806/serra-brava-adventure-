extends RefCounted
class_name Amostra
# O bloco e o corte na mão, no chão, no ícone e na mochila. Ali não há o desenho do chão: as tábuas e os tijolos são de verdade.

const BARRO := ["#a5573f", "#96492f", "#b3654b", "#9d5038"]
const BRUTA := ["#9aa0a6", "#8d939a", "#a5aaaf"]

static func tem(id: StringName) -> bool:
	return Acoes.SOLTOS.get(id, 0) >= Formas.CORTE or id in [&"tijolo_barro", &"telha"]

static func molde(id: StringName) -> Molde:
	var bloco: int = Acoes.SOLTOS[id]
	var m := Molde.new()
	if bloco == Formas.TELHA:
		_telhinha(m)
		return m
	var n := 0
	var inteiro: Array[AABB] = [AABB(Vector3.ZERO, Vector3.ONE)]
	for q in Cortes.caixas(bloco) if bloco >= Formas.CORTE else inteiro:
		n += 1
		_fiadas(m, AABB(q.position - Vector3(0.5, 0, 0.5), q.size), Formas.material(bloco), n)
	return m

# Uma caixa cheia de tábuas deitadas, ou de fiadas de pedra desencontradas.
static func _fiadas(m: Molde, q: AABB, de: int, sorte: int) -> void:
	if de == Mundo.Bloco.PEDRA:
		m.caixa(q.get_center(), q.size, Color(BRUTA[sorte % 3]))
		return
	var alto := 0.25
	var cores: Array = {Mundo.Bloco.TABUA: Carpintaria.CHAO, Mundo.Bloco.TIJOLO: Carpintaria.PEDRA}.get(de, BARRO)
	var longo := 0 if q.size.x >= q.size.z else 2
	for f in roundi(q.size.y / alto):
		var y := q.position.y + (f + 0.5) * alto
		var folga := 0.012 if f % 2 == 1 else 0.0
		var partes := 1 if de == Mundo.Bloco.TABUA else 2
		for p in partes:
			var tam := q.size - Vector3(folga, 0, folga) * 2.0
			tam.y = alto - 0.015
			var c := q.get_center()
			c.y = y
			if partes == 2:
				var corte := 0.38 if f % 2 == 0 else 0.62
				var todo := tam[longo]
				tam[longo] = todo * (corte if p == 0 else 1.0 - corte) - 0.02
				c[longo] += (-todo / 2.0 + tam[longo] / 2.0) if p == 0 else (todo / 2.0 - tam[longo] / 2.0)
			m.caixa(c, tam, Color(cores[(f + p * 2 + sorte) % cores.size()]))

# Um pedaço de telhado: quatro fiadas sobre duas ripas.
static func _telhinha(m: Molde) -> void:
	for x: float in [-0.3, 0.3]:
		m.viga(Vector3(x, 0.05, 0.48), Vector3(x, 0.86, -0.44), 0.1, 0.12, Color(Carpintaria.VIGA[0]))
	var giro := Basis(Vector3.RIGHT, -atan2(0.81, 0.92))
	for f in 4:
		for n in 3:
			var folga := 0.17 if f % 2 == 1 else 0.0
			var de := maxf(-0.5, -0.5 + n * 0.34 - folga)
			var ate := minf(0.5, -0.5 + (n + 1) * 0.34 - folga) if n < 2 else 0.5
			m.caixa(Vector3((de + ate) / 2.0, 0.17 + f * 0.21, 0.42 - f * 0.235), Vector3(ate - de - 0.015, 0.07, 0.36), Color(Telhado.TELHA[(f * 2 + n) % 5]), giro * Basis(Vector3.RIGHT, 0.12))

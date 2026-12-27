extends Node3D
class_name QuedaDoGolem
# Só o desenho do golem vencido: ele se desmonta. Cada pedra cai pra um lado, quica uma vez, fica um pouco e encolhe. Não ocupa lugar.

const FICA_S := 2.2
const ACABA_S := 3.0
const CHAO := {"peito": 0.30, "cintura": 0.18, "quadril": 0.16, "cabeca": 0.16, "braco": 0.18, "ante": 0.22, "mao": 0.20}   # m: até onde a pedra de cada osso cai

const APAGA := ["olhos", "fresta", "pedra"]

var _corpo: CorpoDeGolem
var _ossos: Array[Transform3D] = []
var _pedras: Array[Dictionary] = []  # de cada osso: {v, gira, chao, quicou}, ou vazio em quem apaga
var _ha := 0.0

static func desmontar(golem: Golem, modelo: Node3D) -> void:
	var pai := golem.get_parent()
	if pai == null or not golem.is_inside_tree():  # teste sem cena
		return
	var q := QuedaDoGolem.new()
	pai.add_child(q)
	q.position = golem.corpo.position
	Sons.tocar("porretada", q.position)
	Ogro.tremer(q.position, 3.0)
	modelo.reparent(q)
	modelo.position = Vector3.ZERO
	modelo.rotation = Vector3(0, modelo.rotation.y, 0)
	q._corpo = golem._vivo
	var sorte := golem.fauna.sorte
	for nome: String in q._corpo.corpo.nomes():
		var t := q._corpo.corpo.agora(nome)
		if nome in APAGA:
			q._ossos.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.001), t.origin))
			q._pedras.append({})
			continue
		q._ossos.append(t)
		var fora := Vector3(t.origin.x, 0, t.origin.z).normalized() if Vector2(t.origin.x, t.origin.z).length() > 0.1 else Vector3(0, 0, -0.3)
		q._pedras.append({"v": fora * sorte.randf_range(0.8, 1.7) + Vector3.UP * sorte.randf_range(0.6, 1.6), "gira": Vector3(sorte.randf_range(-4, 4), sorte.randf_range(-2, 2), sorte.randf_range(-4, 4)), "chao": CHAO.get(nome.trim_suffix("_e").trim_suffix("_d"), 0.16), "quicou": false})

func _process(dt: float) -> void:
	_ha += dt
	if _ha > Animal.PISCA_S:
		_corpo.corpo.pintar(&"pisca", 0.0)
	var pele: Array[Transform3D] = []
	for i in _ossos.size():
		var p := _pedras[i]
		if not p.is_empty() and p["v"] != Vector3.ZERO:
			p["v"] += Vector3.DOWN * 13.0 * dt
			_ossos[i].origin += p["v"] * dt
			_ossos[i].basis = Basis.from_euler(p["gira"] * dt) * _ossos[i].basis
			if _ossos[i].origin.y < p["chao"] and p["v"].y < 0:
				_ossos[i].origin.y = p["chao"]
				p["v"] = Vector3.ZERO if p["quicou"] else Vector3(p["v"].x * 0.5, 1.5, p["v"].z * 0.5)
				p["gira"] *= 0.4
				if not p["quicou"]:
					Lascas.poeira(self, Mundo.Bloco.PEDRA, _ossos[i].origin, Vector3.UP)
				p["quicou"] = true
		pele.append(Transform3D(_ossos[i].basis * maxf(0.001, 1.0 - smoothstep(FICA_S, ACABA_S, _ha)), _ossos[i].origin))
	_corpo.corpo.vestir_pronto(pele)
	if _ha >= ACABA_S:
		queue_free()

extends Node3D
class_name QuedaDoGolem
# Só o desenho do golem vencido: ele se desmonta. Cada pedra cai pra um lado, quica uma vez, fica um pouco e encolhe. Não ocupa lugar.

const FICA_S := 2.2
const ACABA_S := 3.0

var _pedras: Array[Dictionary] = []  # {no, v, gira, chao}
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
	var sorte := golem.fauna.sorte
	for nome: String in golem._partes:
		var no: MeshInstance3D = golem._partes[nome]
		no.material_overlay = null
		if nome in ["olhos", "fresta"]:  # apagou
			no.visible = false
			continue
		no.reparent(q)
		var fora := Vector3(no.position.x, 0, no.position.z).normalized() if Vector2(no.position.x, no.position.z).length() > 0.1 else Vector3(0, 0, -0.3)
		q._pedras.append({"no": no, "v": fora * sorte.randf_range(0.8, 1.7) + Vector3.UP * sorte.randf_range(0.6, 1.6), "gira": Vector3(sorte.randf_range(-4, 4), sorte.randf_range(-2, 2), sorte.randf_range(-4, 4)),
			"chao": 0.32 if nome in ["corpo"] else 0.28, "quicou": false})
	modelo.queue_free()

func _process(dt: float) -> void:
	_ha += dt
	for p in _pedras:
		var no: Node3D = p["no"]
		if p["v"] != Vector3.ZERO:
			p["v"] += Vector3.DOWN * 13.0 * dt
			no.position += p["v"] * dt
			no.rotation += p["gira"] * dt
			if no.position.y < p["chao"] and p["v"].y < 0:
				no.position.y = p["chao"]
				p["v"] = Vector3.ZERO if p["quicou"] else Vector3(p["v"].x * 0.5, 1.5, p["v"].z * 0.5)
				p["gira"] *= 0.4
				if not p["quicou"]:
					Lascas.poeira(self, Mundo.Bloco.PEDRA, no.position, Vector3.UP)
				p["quicou"] = true
		no.scale = Vector3.ONE * (1.0 - smoothstep(FICA_S, ACABA_S, _ha))
	if _ha >= ACABA_S:
		queue_free()

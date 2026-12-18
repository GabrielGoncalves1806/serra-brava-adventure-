extends RefCounted
class_name Inventario

const TAMANHO := 24

var slots: Array = []

func adicionar(id: StringName, n: int) -> int:
	var colocado := 0
	while colocado < n and cabe(id, n - colocado):
		_adicionar_um(id)
		colocado += 1
	return n - colocado

func remover(id: StringName, n: int) -> bool:
	if contar(id) < n:
		return false
	var restante := n
	for i in slots.size():
		if slots[i] != null and slots[i]["id"] == id:
			var t: int = slots[i]["n"]
			if t <= restante:
				restante -= t
				slots[i] = null
			else:
				slots[i]["n"] = t - restante
				restante = 0
	return true

func contar(id: StringName) -> int:
	var total := 0
	for s in slots:
		if s != null and s["id"] == id:
			total += s["n"]
	return total

func cabe(id: StringName, n: int) -> bool:
	return _total() + n <= TAMANHO

func mover(de: int, para: int) -> void:
	if de < 0 or de >= slots.size() or slots[de] == null:
		return
	while slots.size() <= para:
		slots.append(null)
	var item: Dictionary = slots[de]
	if slots[para] == null:
		slots[para] = {"id": item["id"], "n": 0}
	slots[para]["n"] += item["n"]
	slots[de] = null

func _total() -> int:
	var t := 0
	for s in slots:
		if s != null:
			t += s["n"]
	return t

func _adicionar_um(id: StringName) -> void:
	for i in slots.size():
		if slots[i] != null and slots[i]["id"] == id:
			slots[i]["n"] += 1
			return
	for i in slots.size():
		if slots[i] == null:
			slots[i] = {"id": id, "n": 1}
			return
	slots.append({"id": id, "n": 1})

extends Node3D
class_name Drops
# Guarda os itens soltos no chão, pra todos serem salvos juntos.

func _ready() -> void:
	add_to_group("persistente")
	add_to_group("passa_junto")

func soltar(id: StringName, n: int, onde: Vector3, atraso := 0.0) -> Drop:
	var d := Drop.new()
	d.configurar(id, n, atraso)
	d.position = onde
	add_child(d)
	return d

func lista() -> Array[Drop]:
	var vivos: Array[Drop] = []
	for d: Drop in get_children():
		if not d.is_queued_for_deletion():
			vivos.append(d)
	return vivos

# Só envelhece: ninguém está lá pra pegar.
func adiantar(dt: float) -> void:
	for d in lista():
		d._idade += dt
		if d._idade >= Drop.ESTRAGA.get(d.id, INF):
			d.queue_free()

func id_save() -> StringName:
	return &"drops"

func salvar() -> Dictionary:
	var itens: Array = []
	for d in lista():
		itens.append([String(d.id), d.n, d.position.x, d.position.y, d.position.z] + ([d.raridade] if d.raridade != "" else []))
	return {"itens": itens}

func carregar(dados: Dictionary) -> void:
	for d in lista():
		d.queue_free()
	for i: Array in dados.get("itens", []):
		soltar(StringName(i[0]), int(i[1]), Vector3(i[2], i[3], i[4])).realcar(i[5] if i.size() > 5 else "")

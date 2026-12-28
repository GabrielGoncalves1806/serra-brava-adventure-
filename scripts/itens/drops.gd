extends Node3D
class_name Drops
# Guarda os itens soltos no chão, pra todos serem salvos juntos.

signal pegaram(d: Drop, quem: Jogador, quanto: int)

var _ultimo := 0  # o número do último que caiu

func _ready() -> void:
	add_to_group("persistente")
	add_to_group("passa_junto")

func soltar(id: StringName, n: int, onde: Vector3, atraso := 0.0) -> Drop:
	if not Jogo.mando:  # o que cai na ilha de um amigo, ele é que diz (ItensNaRede): este some sem ninguém ver
		var nenhum := Drop.new()
		nenhum.configurar(id, n, atraso)
		nenhum.queue_free()
		return nenhum
	return por(id, n, onde, atraso)

func por(id: StringName, n: int, onde: Vector3, atraso := 0.0) -> Drop:
	var d := Drop.new()
	d.configurar(id, n, atraso)
	d.position = onde
	_ultimo += 1
	d.numero = _ultimo
	add_child(d)
	return d

func com_o_numero(qual: int) -> Drop:
	for d in lista():
		if d.numero == qual:
			return d
	return null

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
		for id in Armadura.do_arquivo(StringName(i[0])):
			por(id, int(i[1]), Vector3(i[2], i[3], i[4])).realcar(i[5] if i.size() > 5 else "")
	var numeros: Array = dados.get("numeros", [])  # só na ilha que veio pela rede: ver Visita.retrato
	for k in mini(numeros.size(), lista().size()):
		lista()[k].numero = int(numeros[k])
	for f: Array in dados.get("fincados", []):
		com_o_numero(int(f[0])).fincar(Vector3(f[1], f[2], f[3]), Vector3i(int(f[4]), int(f[5]), int(f[6])))

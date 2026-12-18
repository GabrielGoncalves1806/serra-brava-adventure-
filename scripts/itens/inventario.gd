extends RefCounted
class_name Inventario

const TAMANHO := 24  # 0..5 são a barra rápida
const BARRA := 6
const PILHA := 99

var slots: Array = []  # null ou {id: StringName, n: int}

func _init() -> void:
	slots.resize(TAMANHO)

static func pilha(id: StringName) -> int:
	return 1 if Dados.item(id).has("tool") else PILHA

# Devolve o que NÃO coube. Completa pilha existente antes de abrir outra.
func adicionar(id: StringName, n: int) -> int:
	var resto := n
	for s: Variant in slots:
		if s != null and s["id"] == id:
			var cabe_aqui := mini(resto, pilha(id) - s["n"])
			s["n"] += cabe_aqui
			resto -= cabe_aqui
	for i in TAMANHO:
		if resto > 0 and slots[i] == null:
			slots[i] = {"id": id, "n": mini(resto, pilha(id))}
			resto -= slots[i]["n"]
	if resto != n:
		Eventos.inventario_mudou.emit()
	return resto

# Tudo ou nada.
func remover(id: StringName, n: int) -> bool:
	if contar(id) < n:
		return false
	var resto := n
	for i in range(TAMANHO - 1, -1, -1):
		if slots[i] != null and slots[i]["id"] == id:
			var tira := mini(resto, slots[i]["n"])
			resto -= tira
			slots[i]["n"] -= tira
			if slots[i]["n"] == 0:
				slots[i] = null
	Eventos.inventario_mudou.emit()
	return true

func contar(id: StringName) -> int:
	var total := 0
	for s: Variant in slots:
		if s != null and s["id"] == id:
			total += s["n"]
	return total

func cabe(id: StringName, n: int) -> bool:
	var espaco := 0
	for s: Variant in slots:
		if s == null:
			espaco += pilha(id)
		elif s["id"] == id:
			espaco += pilha(id) - s["n"]
	return espaco >= n

# Mesmo item junta (até a pilha), item diferente troca de lugar.
func mover(de: int, para: int) -> void:
	if de == para or not _existe(de) or not _existe(para) or slots[de] == null:
		return
	var a: Dictionary = slots[de]
	if slots[para] != null and slots[para]["id"] == a["id"]:
		var vai := mini(a["n"], pilha(a["id"]) - slots[para]["n"])
		slots[para]["n"] += vai
		a["n"] -= vai
		if a["n"] == 0:
			slots[de] = null
	else:
		slots[de] = slots[para]
		slots[para] = a
	Eventos.inventario_mudou.emit()

func salvar() -> Array:
	return slots.map(func(s: Variant) -> Variant: return null if s == null else [String(s["id"]), s["n"]])

func carregar(lista: Array) -> void:
	for i in TAMANHO:
		var s: Variant = lista[i] if i < lista.size() else null
		slots[i] = null if s == null else {"id": StringName(s[0]), "n": int(s[1])}
	Eventos.inventario_mudou.emit()

func _existe(i: int) -> bool:
	return i >= 0 and i < TAMANHO

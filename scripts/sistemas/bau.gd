extends RefCounted
class_name Bau
# Guarda qualquer coisa, do mesmo jeito que a mochila.

var slots := Inventario.new()
var aberto := false  # alguém já abriu: baú do mundo só entra na conta da oficina depois disso (Despensa)

func aceita(id: StringName) -> bool:
	return slots.cabe(id, 1)

func inserir(id: StringName, n: int) -> int:
	return slots.adicionar(id, n)

func tirar(id: StringName, n: int) -> int:
	var vai := mini(n, slots.contar(id))
	return vai if vai > 0 and slots.remover(id, vai) else 0

func proximo() -> StringName:
	for s: Variant in slots.slots:
		if s != null:
			return s["id"]
	return &""

func conteudo() -> Dictionary:
	var tudo := {}
	for s: Variant in slots.slots:
		if s != null:
			tudo[s["id"]] = tudo.get(s["id"], 0) + s["n"]
	return tudo

func salvar() -> Dictionary:
	var d := {"slots": slots.salvar()}
	if aberto:
		d["aberto"] = true
	return d

func carregar(d: Dictionary) -> void:
	slots.carregar(d.get("slots", []))
	aberto = d.get("aberto", false)

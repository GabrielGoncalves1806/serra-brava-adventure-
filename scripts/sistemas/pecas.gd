extends RefCounted
class_name Pecas
# O que cada construção da fábrica guarda dentro, pelo nome que está em `peca`, em ESTRUTURAS.

# null = não guarda nada.
static func nova(e: Estrutura) -> RefCounted:
	match e.dados().get("peca", ""):
		"maquina":
			return Triturador.new() if e.tipo == "triturador" else Maquina.new(e.tipo)
		"bau":
			return Bau.new()
		"esteira":
			return Esteira.new(e.giro)
		"quebrador":
			return Quebrador.new(e.celula, e.giro)
		"colocador":
			return Colocador.new(e.celula, e.giro)
		"moinho":
			return Moinho.new(e.celula, e.giro)
		"funil":
			return Funil.new(e.celula, e.giro)
		"filtro":
			return Filtro.new(e.giro)
		"portal":
			return Portal.new()
		"composteira":
			return Composteira.new()
	return null

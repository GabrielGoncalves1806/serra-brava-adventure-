extends RefCounted
class_name Raros
# O que cada bicho solta de raro: `raros` em Animal.ESPECIES, {item: chance de 0 a 1}. Cada item é um sorteio à parte.

const ESPERA := 0.9  # s até a mão puxar: dá tempo de ver o que caiu

static func de(especie: String) -> Dictionary:
	return Animal.linha(especie).get("raros", {})

# vezes = quantas vezes mais sorte; certo = sai pelo menos um (o dourado), e o mais comum deles sai mais.
static func sortear(especie: String, sorte: RandomNumberGenerator, vezes := 1.0, certo := false) -> Array[StringName]:
	var tem := de(especie)
	var sairam: Array[StringName] = []
	for id: String in tem:
		if sorte.randf() < tem[id] * vezes:
			sairam.append(StringName(id))
	if certo and sairam.is_empty() and not tem.is_empty():
		var dado: float = sorte.randf() * tem.values().reduce(func(soma: float, c: float) -> float: return soma + c, 0.0)
		for id: String in tem:
			dado -= tem[id]
			if dado <= 0 or id == tem.keys()[-1]:
				sairam.append(StringName(id))
				break
	return sairam

# Quantas vezes mais sorte esta pessoa tem: o pé de coelho.
static func vezes(quem: Jogador) -> float:
	return Acessorios.SORTE if quem != null and quem.inventario.usa(&"pe_de_coelho") else 1.0

# O primeiro deste bicho: agora o Diário diz o que ele solta. Chamar antes de contar a vitória.
static func apresentar(especie: String) -> void:
	if not de(especie).is_empty() and Jogo.progressao != null and not CadernoDeBichos.venceu(especie):
		Eventos.aviso.emit("Novo no Diário: " + CadernoDeBichos.nome(especie))

# Ele morreu na mão da pessoa: cai o que o sorteio deu, com aviso, som e brilho, e o Diário anota.
static func soltar(a: Animal) -> void:
	Trofeus.soltar(a)
	for id in sortear(a.especie, a.fauna.sorte, vezes(Jogo.jogador), a.dourado != null):
		Jogo.drops.soltar(id, 1, a.corpo.position + Vector3(a.fauna.sorte.randf_range(-0.5, 0.5), 0.6, a.fauna.sorte.randf_range(-0.5, 0.5)), ESPERA).realcar(raridade(id))
		Eventos.fez.emit("raro:%s:%s" % [a.especie, id], 1)
		Sons.tocar("raro")
		Eventos.aviso.emit("Drop raro: %s (%s)" % [Dados.nome(id), por_cento(de(a.especie)[String(id)]) if a.dourado == null else "dourado"])

static func raridade(id: StringName) -> String:
	return Dados.item(id).get("raridade", "raro")

# 0.015 -> "1,5%"
static func por_cento(chance: float) -> String:
	return Ficha.por_extenso(chance * 100.0) + "%"

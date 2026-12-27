extends RefCounted
class_name RecheioDaGeleira
# O que só a geleira tem: as paredes finas de gelo que fecham vãos. O resto dos móveis o Recheio põe, letra por letra, como em qualquer dungeon.

static func ligar(vivas: SalasVivas) -> void:
	var d := vivas.masmorra
	for k in d.planta.portas.size():
		if d.planta.portas[k].tapa == "gelo" and not d.estado.ligadas.has(GeloDoVao.chave(k)) and d.estado.vitorias == 0:
			var g := GeloDoVao.new()
			g.por(d, k)
			Recheio.fincar(vivas, g)
			vivas.moveis.append(g)

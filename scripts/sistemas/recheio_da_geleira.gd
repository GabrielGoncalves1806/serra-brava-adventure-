extends RefCounted
class_name RecheioDaGeleira
# O que só a geleira tem: a boca de gelo lá em cima, e as paredes finas de gelo que fecham vãos. O resto dos móveis o Recheio põe, letra por letra, como em qualquer dungeon.

# Com todo móvel no lugar, e a boca lá de cima também.
static func ligar(vivas: SalasVivas) -> void:
	var d := vivas.masmorra
	for k in d.planta.portas.size():
		if d.planta.portas[k].tapa == "gelo" and not d.estado.ligadas.has(GeloDoVao.chave(k)) and d.estado.vitorias == 0:
			var g := GeloDoVao.new()
			g.por(d, k)
			Recheio.fincar(vivas, g)
			vivas.moveis.append(g)
	for m in vivas.moveis.duplicate():
		if m is GeloDaChave and d.estado.feitas.has(m.sala):
			vivas.moveis.erase(m)
			m.arrancar()
	for m in vivas.moveis:
		if m is FarolDaGeleira:
			(m as FarolDaGeleira).ligar()

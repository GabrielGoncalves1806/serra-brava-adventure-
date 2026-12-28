extends RefCounted
class_name Despensa
# Os baús que a oficina alcança: perto, e que já são de alguém. Só baú: máquina, funil e o que é de dungeon ficam de fora.

const ALCANCE := 8.0  # m de quem fabrica

# O que há dentro de cada um, o mais perto primeiro.
static func baus(quem: Jogador) -> Array[Inventario]:
	var achados: Array = []
	for e: Estrutura in Jogo.construcao.todas() if Jogo.construcao != null else []:
		var longe := e.position.distance_to(quem.corpo.position)
		if longe > ALCANCE:
			continue
		var bau := Jogo.fabrica.peca(e) as Bau
		if bau != null and conta(e.celula, bau):
			achados.append([longe, bau.slots])
	achados.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var perto: Array[Inventario] = []
	for a: Array in achados:
		perto.append(a[1])
	return perto

# O que há neles todos, somado: id -> n.
static func contar(baus_perto: Array[Inventario]) -> Dictionary:
	var tudo := {}
	for bau in baus_perto:
		for s: Variant in bau.slots.slice(0, Inventario.TAMANHO):
			if s != null:
				tudo[s["id"]] = tudo.get(s["id"], 0) + s["n"]
	return tudo

# Baú do mundo que ninguém abriu não entra na conta: o que está nele ainda é pra ser achado.
static func conta(p: Vector3i, bau: Bau) -> bool:
	return bau.aberto or not _nasceu_no_mundo(p)

# Reconhece pelo lugar, que vem da semente: assim a partida de antes vale igual. Lugar novo que ponha baú no mundo entra aqui.
static func _nasceu_no_mundo(p: Vector3i) -> bool:
	var listas: Array = [Terreno.da(Jogo.semente).ruinas.baus]
	if Jogo.arquipelago != null:
		for ilha: Ilha in Jogo.arquipelago.prontas.values():
			listas.append(ilha.baus)
	if listas.any(func(lista: Array) -> bool: return lista.any(func(b: Dictionary) -> bool: return b["pos"] == p)):
		return true
	return Jogo.ravinas != null and Jogo.ravinas.tem_bau(p)

# O pedido de fabricar, atendido: a mesa e os baús são os de perto de quem pediu.
static func fabricar(pedido: Dictionary) -> String:
	var quem: Jogador = pedido["quem"]
	var receita: Dictionary = Dados.receitas().filter(func(r: Dictionary) -> bool: return r["id"] == pedido["receita"])[0]
	var estacoes := Jogo.construcao.estacoes_perto(quem.corpo.position)
	var perto := baus(quem)
	if Craft.fabricar(receita, quem.inventario, estacoes, perto):
		return ""
	var motivo := Craft.motivo(receita, quem.inventario, estacoes, contar(perto))
	return motivo if motivo != "" else "Não coube na mochila"

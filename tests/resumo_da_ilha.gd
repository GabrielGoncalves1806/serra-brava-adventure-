extends RefCounted
# O que uma ilha tem agora, em poucas linhas, pra comparar a de dois jogos. Fica de fora o que é de cada pessoa.

# `agua` é só a lista de quem olhar de novo, que se enche ao abrir; a água mesmo está em `mundo`.
const DE_CADA_UM := ["jogador", "status", "sono", "jogo", "mapa", "descobertas", "agua", "visitantes"]

static func tirar(p: Principal) -> Dictionary:
	p.objetos.terminar()
	var r := {"semente": Jogo.semente, "blocos": hash(Jogo.mundo.blocos), "mexidos": Jogo.mundo.diferencas.size()}
	var objetos: Array = p.objetos._vivos.values().map(func(o: ObjetoMundo) -> String: return "%s %s" % [o.tipo, o.celula])
	objetos.sort()
	r["objetos"] = [objetos.size(), hash(objetos)]
	var sistemas: Dictionary = Salvar.retrato()["sistemas"]
	for nome: String in sistemas:
		if not nome in DE_CADA_UM:
			r["s_" + nome] = JSON.stringify(sistemas[nome])
	return JSON.parse_string(JSON.stringify(r))

# As chaves em que os dois não batem.
static func difere(a: Dictionary, b: Dictionary) -> Array:
	var todas := a.merged(b).keys()
	return todas.filter(func(k: String) -> bool: return a.get(k) != b.get(k))

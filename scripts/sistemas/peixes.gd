extends RefCounted
class_name Peixes
# O que morde em cada água, e quando. Tudo com o id do modelo e do desenho: `peixe_<nome>`. O comum vira o item `peixe`; o raro é um item.

# peixes = [id, peso no sorteio]; raro = um só, com a chance de cada fisgada
const LUGARES := {
	"mar": {"nome": "Mar", "peixes": [[&"peixe_sardinha", 5], [&"peixe_baiacu", 3], [&"peixe_lula", 4]], "raro": &"peixe_lua", "chance": 0.03},
	"rio": {"nome": "Rio", "peixes": [[&"peixe_lambari", 5], [&"peixe_traira", 4]], "raro": &"peixe_dourado", "chance": 0.035},
	"pantano": {"nome": "Pântano", "peixes": [[&"peixe_bagre", 4], [&"peixe_piranha", 4]], "raro": &"peixe_pirarucu", "chance": 0.03},
	"caverna": {"nome": "Lago da caverna", "peixes": [[&"peixe_bagre_cego", 1]], "raro": &"peixe_lanterna", "chance": 0.05},
}
# quando = "dia", "noite" ou "" (sempre); carne = quantos `peixe` ele dá; tamanho = m, do focinho ao rabo
const PEIXES := {
	&"peixe_sardinha": {"nome": "Sardinha", "quando": "", "carne": 1, "tamanho": 0.4},
	&"peixe_baiacu": {"nome": "Baiacu", "quando": "dia", "carne": 2, "tamanho": 0.45},
	&"peixe_lula": {"nome": "Lula", "quando": "noite", "carne": 2, "tamanho": 0.55},
	&"peixe_lua": {"nome": "Peixe-lua", "quando": "", "carne": 0, "tamanho": 1.0},
	&"peixe_lambari": {"nome": "Lambari", "quando": "dia", "carne": 1, "tamanho": 0.32},
	&"peixe_traira": {"nome": "Traíra", "quando": "", "carne": 2, "tamanho": 0.6},
	&"peixe_dourado": {"nome": "Dourado", "quando": "", "carne": 0, "tamanho": 0.85},
	&"peixe_bagre": {"nome": "Bagre", "quando": "", "carne": 2, "tamanho": 0.6},
	&"peixe_piranha": {"nome": "Piranha", "quando": "dia", "carne": 1, "tamanho": 0.42},
	&"peixe_pirarucu": {"nome": "Pirarucu", "quando": "", "carne": 0, "tamanho": 1.15},
	&"peixe_bagre_cego": {"nome": "Bagre-cego", "quando": "", "carne": 2, "tamanho": 0.55},
	&"peixe_lanterna": {"nome": "Peixe-lanterna", "quando": "", "carne": 0, "tamanho": 0.65},
}
const LIXO := 0.12  # de cada fisgada que não é rara
const DIZ := {
	&"bota_velha": ["Uma bota velha. O outro pé ainda deve estar por aí", "Uma bota velha, com um dedo de fora. Melhor não perguntar"],
	&"patinho": ["Um patinho de borracha. Ele te olha sem julgar", "Um patinho de borracha! Quem perdeu deve estar triste até hoje"],
	&"garrafa_bilhete": ["O bilhete diz: «Aqui não morde nada. Vá mais pra esquerda»", "O bilhete diz: «Vende-se barco. Motivo: afundou»",
		"O bilhete diz: «Se você leu isto, me deve uma vara nova»", "O bilhete diz: «Socorro, estou preso numa garrafa. Ass.: o bilhete»", "O bilhete diz: «Comprar cipó, graveto e paciência»"],
}
const POUCA := 9     # blocos de água em volta da boia, contando o dela, num quadrado de 5
const NO_ESCURO := 3.0  # m de rocha em cima: é lago de caverna

static func nome(id: StringName) -> String:
	return PEIXES[id]["nome"] if PEIXES.has(id) else Dados.nome(id)

static func e_raro(id: StringName) -> bool:
	return PEIXES.has(id) and PEIXES[id]["carne"] == 0

# Que água é esta célula: uma chave de LUGARES, ou "" com o motivo em `porque_nao`.
static func lugar(m: Mundo, p: Vector3i) -> String:
	if porque_nao(m, p) != "":
		return ""
	if m.fundo(Vector3(p) + Vector3(0.5, 1.0, 0.5)) >= NO_ESCURO:
		return "caverna"
	return {Terreno.Bioma.MAR: "mar", Terreno.Bioma.PANTANO: "pantano"}.get(m.bioma(Vector3(p) + Vector3(0.5, 0, 0.5)), "rio")

static func porque_nao(m: Mundo, p: Vector3i) -> String:
	if m.selado(p) or m.agua(p) != Mundo.FONTE:
		return "Nesta água não tem peixe"
	var tem := 0
	for x in range(-2, 3):
		for z in range(-2, 3):
			tem += int(m.agua(p + Vector3i(x, 0, z)) == Mundo.FONTE)
	return "" if tem >= POUCA else "É água de menos pra ter peixe"

# O que mordeu. vezes = quantas vezes mais sorte com o raro.
static func sortear(onde: String, noite: bool, sorte: RandomNumberGenerator, vezes := 1.0) -> StringName:
	var l: Dictionary = LUGARES[onde]
	if sorte.randf() < l["chance"] * vezes:
		return l["raro"]
	if sorte.randf() < LIXO:
		return DIZ.keys()[sorte.randi() % DIZ.size()]
	var podem: Array = l["peixes"].filter(func(x: Array) -> bool: return aparece(x[0], noite))
	var dado: float = sorte.randf() * podem.reduce(func(soma: float, x: Array) -> float: return soma + x[1], 0.0)
	for x: Array in podem:
		dado -= x[1]
		if dado <= 0.0:
			return x[0]
	return podem[-1][0]

static func aparece(id: StringName, noite: bool) -> bool:
	return PEIXES[id]["quando"] in ["", "noite" if noite else "dia"]

# O que vai pra mochila: [id, quantos].
static func vira(id: StringName) -> Array:
	return [&"peixe", PEIXES[id]["carne"]] if PEIXES.has(id) and not e_raro(id) else [id, 1]

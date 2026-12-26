extends RefCounted
class_name Regua
# A régua da ferramenta: quantos golpes cada coisa aguenta, por nível de quem bate. O jogo bate por aqui e a ficha do item lê daqui.

# nível da ferramenta certa:  0 = mão ou outra ferramenta, 1 primitiva, 2 pedra, 3 cobre, 4 ferro; 5 a 7 esperam metal novo. 0 golpes = nem arranha.
const GOLPES := {
	"pedra": [12, 9, 7, 6, 5, 4, 3, 2],
	"rocha": [0, 12, 9, 8, 7, 5, 4, 3],  # ruína e pedra solta
	"carvao": [0, 8, 6, 5, 4, 3, 2, 1],
	"cobre": [0, 0, 9, 7, 6, 5, 4, 3],
	"estanho": [0, 0, 10, 8, 7, 5, 4, 3],
	"cristal": [0, 0, 8, 7, 6, 5, 4, 3],
	"ferro": [0, 0, 0, 10, 8, 6, 5, 4],
	"arvore": [24, 12, 9, 7, 6, 5, 4, 3],
	# o que é mole, e o que a própria pessoa assentou: sai depressa
	"terra": [3, 2, 1, 1, 1, 1, 1, 1],
	"neve": [2, 1, 1, 1, 1, 1, 1, 1],
	"tabua": [4, 2, 1, 1, 1, 1, 1, 1],
	"tijolo": [12, 6, 3, 2, 2, 2, 2, 2],
}
const DURAS := ["pedra", "rocha", "carvao", "cobre", "estanho", "cristal", "ferro", "arvore"]  # nestas nenhum nível empata com o de antes
const TAMANHO := 24.0  # a `vida` de uma coisa de tamanho normal: a árvore grande tem mais, o veio pobre tem menos

static func ferramenta(dureza: String) -> String:
	return "axe" if dureza == "arvore" else "pick"

# O nível do item contra isto: só o da ferramenta certa conta.
static func nivel(item: StringName, dureza: String) -> int:
	var info := Dados.item(item)
	return int(info["tier"]) if info.get("tool", "") == ferramenta(dureza) else 0

# 0 = não dá com isto.
static func golpes(dureza: String, item: StringName, vida := TAMANHO) -> int:
	var n: int = GOLPES[dureza][nivel(item, dureza)]
	return maxi(1, roundi(n * vida / TAMANHO)) if n > 0 else 0

# O nível mais baixo que dá conta.
static func minimo(dureza: String) -> int:
	return (GOLPES[dureza] as Array).find_custom(func(n: int) -> bool: return n > 0)

# O que dizer a quem bate com o que não dá conta.
static func precisa(dureza: String) -> String:
	if minimo(dureza) <= 1:
		return "Precisa de uma picareta na mão"
	return "Precisa de " + Dados.nome(StringName("picareta%d" % minimo(dureza))).to_lower()

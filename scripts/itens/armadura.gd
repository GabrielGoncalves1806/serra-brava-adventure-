extends RefCounted
class_name Armadura
# As três peças de cada armadura, e o que elas dão: cada uma tira um terço do mal que é da armadura dela, e as três juntas tiram tudo e dão um jeito de lutar.
# Os números de cada peça (`peca`, `conjunto`, `defende`) moram em data/itens.json. Quem está vestida é o Inventario que sabe.

const PECAS := ["capacete", "colete", "calca"]  # na ordem do corpo, de cima pra baixo
const CONJUNTOS := ["couro", "ferro", "ogro", "escama"]
const TETO := 0.62        # do golpe: o conjunto que mais segura
const CONTRA := {&"lento": "couro", &"veneno": "ogro", &"fogo": "escama"}  # mal -> a armadura que segura ele
const ESCUDO := 0.5       # do que o escudo cansa, com as três de ferro
const ESMAGA := 0.5       # do golpe que esmaga, o que passa no escudo com as três de ferro
const ROLA := 2.0 / 3.0   # do que rolar cansa, com as três de couro
const BATE := 1.15        # vezes o dano em bicho, com as três de ogro

static func de(id: StringName) -> String:
	return Dados.item(id).get("conjunto", "")

static func peca(id: StringName) -> String:
	return Dados.item(id).get("peca", "")

# As três numa coisa só, de partida de antes de 28/12/2026. Vale o mesmo que elas, e se reparte assim que há lugar (repartir).
static func inteira(id: StringName) -> bool:
	return de(id) != "" and peca(id) == ""

static func as_tres(qual: String) -> Array[StringName]:
	var ids: Array[StringName] = []
	for p: String in PECAS:
		ids.append(StringName(p + "_" + qual))
	return ids

static func repartida(id: StringName) -> Array[StringName]:
	return as_tres(de(id)) if inteira(id) else ([id] as Array[StringName])

# Ao abrir a partida, o que está no chão ou num corpo, sem conta de lugar, já sai em três. A ilha de um amigo chega como está nele: lugar e número têm que ser os mesmos nos dois lados.
static func do_arquivo(id: StringName) -> Array[StringName]:
	return repartida(id) if Jogo.mando else ([id] as Array[StringName])

# O mesmo pra um baú ou uma mochila que acabou de ser lida.
static func ao_abrir(inv: LugaresDoInventario) -> void:
	if Jogo.mando:
		repartir(inv)

static func tem_inteira(inv: LugaresDoInventario) -> bool:
	return inv.slots.any(func(s: Variant) -> bool: return s != null and inteira(s["id"]))

# A vestida se reparte no corpo; a guardada, em volta dela. Só se couberem as três: senão ela fica como está, e nada se perde.
static func repartir(inv: LugaresDoInventario) -> void:
	for i in inv.slots.size():
		if inv.slots[i] == null or not inteira(inv.no(i)):
			continue
		var vagos: Array = inv.guardam().filter(func(k: int) -> bool: return inv.slots[k] == null)
		var no_corpo := i == Inventario.ARMADURA and inv.slots.size() > Inventario.CALCA
		var pra := [i, vagos.pop_front(), vagos.pop_front()]
		if no_corpo:
			vagos = inv.guardam().filter(func(k: int) -> bool: return inv.slots[k] == null)
			pra = [Inventario.CABECA if inv.slots[Inventario.CABECA] == null else vagos.pop_front(), i, Inventario.CALCA if inv.slots[Inventario.CALCA] == null else vagos.pop_front()]
		if pra.has(null):
			continue
		var pecas := as_tres(de(inv.no(i)))
		for k in 3:
			inv.slots[pra[k]] = {"id": pecas[k], "n": 1}
		inv.avisar()

# Quanto o conjunto dela segura, de 0 a 1.
static func do_conjunto(qual: String) -> float:
	return as_tres(qual).reduce(func(soma: float, id: StringName) -> float: return soma + Dados.item(id)["defende"], 0.0)

# O que ela segura deste mal (Males), de 0 a 1. 1 = não pega.
static func segura(inv: LugaresDoInventario, mal: StringName) -> float:
	return inv.pecas_de(CONTRA[mal]) / 3.0 if CONTRA.has(mal) else 0.0

static func rola(inv: LugaresDoInventario) -> float:
	return ROLA if inv.pecas_de("couro") == 3 else 1.0

static func escudo_cansa(inv: LugaresDoInventario) -> float:
	return lerpf(1.0, ESCUDO, inv.pecas_de("ferro") / 3.0)

static func bate(inv: LugaresDoInventario) -> float:
	return BATE if inv.pecas_de("ogro") == 3 else 1.0

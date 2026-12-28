extends RefCounted
class_name LugaresDoInventario
# Os lugares do Inventario, e o que se veste: quem entra em cada um, o que está vestido e como o corpo vai no save. Mexer nos itens é com o Inventario, que é este mais as mãos.

const TAMANHO := 26  # do jogador: 0..7 são a barra rápida, e o resto a mochila
const BARRA := 8
const BAU := 24      # e do baú, que não tem barra
const BARRA_DE_ANTES := 6  # até 28/12/2026 a barra tinha seis e a lista do save, 24
const PILHA := 99
# Só o jogador tem estes, depois dos outros: o que está neles não conta como mochila.
const CASACO := 26
const SEGUNDA := 27  # a segunda mão
const CINTURA := 28  # o primeiro do cinto
const ARMADURA := 29  # o colete, por cima do casaco. A inteira de antes também vai aqui
const BOTA := 30     # a especial; a comum vem com a calça
const COSTAS := 31
const PESCOCO := 32
const CABECA := 33
const LUVA := 34
const ANEL := 35     # nada vai aqui ainda
const CINTO: Array[int] = [CINTURA, 36, 37]
const CALCA := 38
const DA_ARMADURA := {"capacete": CABECA, "colete": ARMADURA, "calca": CALCA}
const ACESSORIOS: Array[int] = [BOTA, COSTAS, PESCOCO, CABECA, LUVA, ANEL, CINTURA, 36, 37]  # onde se veste acessório; dois iguais não somam
const DE_ANTES: Array[int] = [BOTA, COSTAS, PESCOCO]  # até 28/12/2026 eram só estes, e qualquer acessório ia em qualquer um
const BOLSO: Array[int] = [39, 40, 41, 42, 43, 44]  # os seis que a mochila das costas dá: enquanto ela está vestida, valem como mochila
const DAS_COSTAS := &"mochila_de_viajante"
const NAO_SAI := "Esvazie um pouco antes: o que está na mochila das costas não cabe no resto"
const DO_CANTO := {"pe": [BOTA], "costas": [COSTAS], "pescoco": [PESCOCO], "cabeca": [CABECA], "mao": [LUVA], "anel": [ANEL], "cinto": CINTO, "peito": CINTO, "mochila": CINTO}  # o canto do corpo em que o acessório aparece -> os lugares dele

var slots: Array = []  # null ou {id: StringName, n: int}
var calada := false     # a de um amigo, em quem hospeda: mexer nela não é da conta das telas daqui
var cabem := BAU       # quantos guardam coisa; depois deles vêm os do corpo

func avisar() -> void:
	if not calada:
		Eventos.inventario_mudou.emit()

# Quantos deste item cabem no slot `i`, se ele estivesse vazio.
static func limite(i: int, id: StringName) -> int:
	if i >= BOLSO[0]:
		return pilha(id)
	if i == SEGUNDA:  # tocha, lampião ou escudo; o fogo da geleira não se guarda
		return pilha(id) if _e(id, "shield") or Dados.item(id).has("light") and id != ChamaViva.ITEM else 0
	return int(i in lugares_de(id)) if i >= CASACO else pilha(id)

static func _e(id: StringName, tool: String) -> bool:
	return Dados.item(id).get("tool", "") == tool

# Os lugares do corpo que são deste item. Tocha não tem: ela vai na mão que a pessoa quiser.
static func lugares_de(id: StringName) -> Array:
	if Dados.item(id).has("acessorio"):
		return DO_CANTO.get(Dados.item(id)["acessorio"], [])
	if id in Lampiao.DA_CINTURA:
		return CINTO
	if _e(id, "armor"):
		return [DA_ARMADURA.get(Armadura.peca(id), ARMADURA)]
	return [SEGUNDA] if _e(id, "shield") else ([CASACO] if id == &"casaco" else [])

# O primeiro deles, ou -1.
static func lugar_de(id: StringName) -> int:
	return -1 if lugares_de(id).is_empty() else lugares_de(id)[0]

# O lugar do corpo em que ela veste isto agora, ou -1. Acessório igual ao que já usa, ou uma segunda luz no cinto, não.
func _livre_pra(id: StringName) -> int:
	if usa(id) or id in Lampiao.DA_CINTURA and luz_da_cintura() != &"":
		return -1
	for i: int in lugares_de(id):
		if slots.size() > i and slots[i] == null:
			return i
	return -1

# Há os seis lugares da mochila das costas? Com algo neles, mesmo que ela falte, eles aparecem: o que está lá nunca fica escondido.
func bolso_aberto() -> bool:
	return slots.size() > BOLSO[0] and (usa(DAS_COSTAS) or BOLSO.any(func(i: int) -> bool: return slots[i] != null))

# Os lugares que guardam coisa agora, na ordem em que enchem.
func guardam() -> Array:
	return range(cabem) + (BOLSO if bolso_aberto() else [])

# O que os outros veem nela, além do casaco: {"cintura": a luz, "capacete": id, "armadura": o colete, "calca": id, "acessorio1": id, ...}. Vai assim no save de quem desmaiou.
func veste() -> Dictionary:
	var tem := {}
	if luz_da_cintura() != &"":
		tem["cintura"] = luz_da_cintura()
	for par: Array in [["capacete", CABECA], ["armadura", ARMADURA], ["calca", CALCA]]:
		if Armadura.de(no(par[1])) != "":
			tem[par[0]] = no(par[1])
	var usados := acessorios()
	for k in usados.size():
		tem["acessorio%d" % (k + 1)] = usados[k]
	return tem

# Os que ela veste, na ordem dos lugares.
func acessorios() -> Array[StringName]:
	var tem: Array[StringName] = []
	for i in ACESSORIOS:
		if slots.size() > i and Dados.item(no(i)).has("acessorio"):
			tem.append(no(i))
	return tem

# A que vai pendurada no cinto, em qualquer dos três, ou &"".
func luz_da_cintura() -> StringName:
	for i in CINTO:
		if slots.size() > i and no(i) in Lampiao.DA_CINTURA:
			return no(i)
	return &""

# Este acessório está vestido? Na mochila ele não faz nada.
func usa(id: StringName) -> bool:
	for i in ACESSORIOS:  # sem montar lista: quem anda pergunta isto várias vezes por quadro
		if slots.size() > i and slots[i] != null and slots[i]["id"] == id:
			return true
	return false

# O acessório que se calça na mão, ou &"".
func na_mao() -> StringName:
	for id in acessorios():
		if Dados.item(id)["acessorio"] == "mao":
			return id
	return &""

# Quantas das três peças desta armadura estão no corpo (Armadura.CONJUNTOS). A inteira de antes vale pelas três.
func pecas_de(qual: String) -> int:
	var n := 0
	for i: int in DA_ARMADURA.values():
		if slots.size() > i and slots[i] != null and Armadura.de(no(i)) == qual:
			n += 3 if Armadura.inteira(no(i)) else 1
	return mini(n, 3)

# A armadura que está completa, ou "".
func conjunto() -> String:
	for qual: String in Armadura.CONJUNTOS:
		if pecas_de(qual) == 3:
			return qual
	return ""

# Quanto de cada golpe de bicho fica nas peças da armadura, somadas, e do que passa, no coração de pedra. De 0 a 1.
func defesa() -> float:
	var veste := 0.0
	for i: int in DA_ARMADURA.values():
		veste += Dados.item(no(i)).get("defende", 0.0)
	return 1.0 - (1.0 - minf(veste, Armadura.TETO)) * (1.0 - (Acessorios.CORACAO_SEGURA if usa(&"coracao_de_pedra") else 0.0))

# O id do que está no slot, ou &"".
func no(i: int) -> StringName:
	return &"" if slots[i] == null else slots[i]["id"]

static func pilha(id: StringName) -> int:
	return 1 if Dados.item(id).has("tool") or Dados.item(id).has("acessorio") else PILHA

static func _gravar(lista: Array) -> Array:
	return lista.map(func(s: Variant) -> Variant: return null if s == null else [String(s["id"]), s["n"]])

# Quem encaixa de verdade é o Inventario. Devolve o que não coube.
func _encaixar(_id: StringName, n: int, _onde: Array, _avisa := true) -> int:
	return n

# O que está no corpo vai à parte: a lista de cima não muda de forma, e save velho abre. Lugar novo entra no fim: no save velho vem vazio, e vazio nem se grava.
func salvar_lugares() -> Array:
	return _sem_o_fim(slots.slice(cabem, BOLSO[0]))

# O mesmo, como a versão de antes entende: casaco, 2ª mão, luz, armadura e três acessórios quaisquer. O que não cabe nela só vai em `salvar_lugares`.
func salvar_corpo() -> Array:
	var lista := slots.slice(cabem, DE_ANTES.back() + 1)
	lista[CINTURA - cabem] = null
	var outros := []
	for i in ACESSORIOS:
		if slots[i] != null and no(i) in Lampiao.DA_CINTURA:
			if lista[CINTURA - cabem] == null:
				lista[CINTURA - cabem] = slots[i]
		elif slots[i] != null and not i in DE_ANTES:
			outros.append(slots[i])
	for i in DE_ANTES:
		if lista[i - cabem] == null and not outros.is_empty():
			lista[i - cabem] = outros.pop_front()
	return _sem_o_fim(lista)

static func _sem_o_fim(lista: Array) -> Array:
	var nova := _gravar(lista)
	while nova.size() > SEGUNDA - CASACO + 1 and nova.back() == null:
		nova.pop_back()
	return nova

# O que `salvar_lugares` gravou, ou o `corpo` de antes; null = partida de antes destes slots: veste o casaco que estiver na mochila.
# Acessório que não está num lugar dele vai pro certo; sem lugar, pra mochila, e com ela cheia fica onde couber até ter. Devolve os que foram pra mochila.
func carregar_corpo(lista: Variant) -> Array[StringName]:
	for i in range(cabem, slots.size()):
		var s: Variant = lista[i - cabem] if lista != null and i - cabem < lista.size() else null
		slots[i] = null if s == null else {"id": StringName(s[0]), "n": int(s[1])}
	var perdidos: Array[Dictionary] = []
	for i in ACESSORIOS:
		if slots[i] != null and limite(i, no(i)) < 1:
			perdidos.append(slots[i])
			slots[i] = null
	var sem_lugar: Array[Dictionary] = []
	for s in perdidos:
		if _livre_pra(s["id"]) >= 0:
			slots[_livre_pra(s["id"])] = s
		else:
			sem_lugar.append(s)
	var sairam: Array[StringName] = []
	for s in sem_lugar:
		if _encaixar(s["id"], s["n"], range(cabem)) == 0:
			sairam.append(s["id"])
		else:
			slots[ACESSORIOS.filter(func(i: int) -> bool: return slots[i] == null)[0]] = s
	for i in cabem:
		if lista == null and slots[CASACO] == null and no(i) == &"casaco":
			slots[CASACO] = {"id": &"casaco", "n": 1}
			slots[i]["n"] -= 1
			if slots[i]["n"] <= 0:
				slots[i] = null
	avisar()
	return sairam

# O que está na mochila das costas; [] = nada.
func salvar_bolso() -> Array:
	return _gravar(slots.slice(BOLSO[0])) if BOLSO.any(func(i: int) -> bool: return slots[i] != null) else []

func carregar_bolso(lista: Array) -> void:
	for k in mini(lista.size(), BOLSO.size()):
		slots[BOLSO[k]] = null if lista[k] == null else {"id": StringName(lista[k][0]), "n": int(lista[k][1])}
	Armadura.repartir(self)  # é a última parte da mochila a chegar
	avisar()

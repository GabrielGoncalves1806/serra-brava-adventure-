extends RefCounted
class_name Passado
# Partida de antes da árvore de caminhos: o jogo daquele tempo não anotava bicho, cama, ilha nem casaco vestido. Aqui se descobre o que a pessoa já fez,
# pelo que ela tem, vestiu, construiu e já viu. Na dúvida conta como feito: pior é pedir de novo o que ela já fez.

const DE_CAVERNA := ["cobre", "estanho", "ferro", "cristal", "carvao_pedra"]
const DIAS_DE_LOBO := 4  # com espada na mão há tantos dias, algum já caiu
const SAI_COM := {"cobre": "picareta2", "estanho": "picareta2", "ferro": "picareta3"}
const TRABALHAVA := {"serraria": "serrou", "esteira": "transportou", "fornalha_eletrica": "fundiu_sozinha"}

# feitos: as condições que o save já traz; feito: Progressao.feito. Devolve condição -> quantas vezes.
static func lembrar(feitos: Array, feito: Callable) -> Dictionary:
	var d := {}
	_do_que_tem(d)
	_do_que_construiu(d)
	for c: String in feitos + d.keys():
		_do_que_ela_e_feita(c.get_slice(":", 0), c.get_slice(":", 1), d)
	_de_onde_andou(d, feito)
	_do_que_enfrentou(d, feito)
	return d

static func _do_que_tem(d: Dictionary) -> void:
	for s: Variant in Jogo.inventario.slots if Jogo.inventario != null else []:
		if s != null:
			d["fabricou:" + s["id"]] = 1
			d["extraiu:" + s["id"]] = 1
	if Jogo.inventario != null and Jogo.inventario.slots.size() > Inventario.CASACO and Jogo.inventario.no(Inventario.CASACO) == &"casaco":
		d["vestiu:casaco"] = 1

static func _do_que_construiu(d: Dictionary) -> void:
	if Jogo.construcao == null:
		return
	var achados: Array = Terreno.da(Jogo.semente).ruinas.baus.map(func(b: Dictionary) -> Vector3i: return b["pos"]) if Jogo.semente != 0 else []
	for e: Estrutura in Jogo.construcao.todas():
		if not achados.has(e.celula):  # o baú da ruína já estava lá
			d["construiu:" + e.tipo] = 1
			d["fabricou:" + e.tipo] = 1
			if TRABALHAVA.has(e.tipo):
				d[TRABALHAVA[e.tipo]] = 1

# Quem fez uma coisa passou por tudo o que ela pede: material, ferramenta de antes e mesa.
static func _do_que_ela_e_feita(verbo: String, id: String, d: Dictionary) -> void:
	if verbo == "extraiu" and SAI_COM.has(id):
		_passou_por("fabricou", SAI_COM[id], d)
	if verbo == "construiu":
		_passou_por("fabricou", id, d)
	if verbo != "fabricou":
		return
	for r: Dictionary in Descobertas.de_antes():
		if r["saida"] != id or id in ["graveto", "tocha", "pele"]:  # destes há outro jeito de ter
			continue
		for material: String in r["custo"]:
			_passou_por("fabricou" if Dados.receitas_arr.any(func(x: Dictionary) -> bool: return x["saida"] == material) else "extraiu", material, d)
		if r["exige"] != null:
			_passou_por("fabricou", r["exige"], d)
		if r["estacao"] != "":
			_passou_por("construiu", Descobertas.MESAS[r["estacao"]], d)

static func _passou_por(verbo: String, id: String, d: Dictionary) -> void:
	if not d.has(verbo + ":" + id):
		d[verbo + ":" + id] = 1
		_do_que_ela_e_feita(verbo, id, d)

static func _de_onde_andou(d: Dictionary, feito: Callable) -> void:
	if feito.call("dica:caverna") or DE_CAVERNA.any(func(m: String) -> bool: return feito.call("extraiu:" + m)):
		d["entrou:caverna"] = 1
	if feito.call("plantou"):  # quem plantou comeu
		d["colheu"] = 3
	if Jogo.pomar != null:
		var pes: Array = Jogo.pomar.salvar()["lista"]
		if feito.call("dica:muda") or not pes.is_empty():
			d["plantou_muda"] = 1
		d["cresceu_muda"] = pes.filter(func(pe: Array) -> bool: return pe[5] == 2).size()
	if Jogo.sono != null and Jogo.sono.cama != Sono.NENHUMA:
		d["dormiu"] = 1
	if Jogo.barcos != null and not Jogo.barcos.lista.is_empty() or feito.call("fabricou:barco"):
		d["fabricou:barco"] = 1
		d["navegou"] = 1
	if Jogo.mapa == null:
		return
	if not Jogo.mapa.marcadores.is_empty():
		d["marcou"] = 1
	for ilha: Dictionary in Ilhas.lista(Jogo.semente):
		if _pisou(ilha):
			d["chegou:" + ilha["id"]] = 1
			if ilha["id"] == "partida":
				d["chegou:baia"] = 1

# O mapa se abre até 42 m de quem anda: visto bem pra dentro da praia, a pessoa estava em terra.
static func _pisou(ilha: Dictionary) -> bool:
	var ate := int((ilha["raio"] - Mapa.RAIO) / Mapa.QUADRA) * Mapa.QUADRA
	for x in range(-ate, ate + 1, Mapa.QUADRA):
		for z in range(-ate, ate + 1, Mapa.QUADRA):
			if x * x + z * z <= ate * ate and Jogo.mapa.visto(ilha["centro"].x + x, ilha["centro"].y + z):
				return true
	return false

static func _do_que_enfrentou(d: Dictionary, feito: Callable) -> void:
	var espada: bool = ["espada_cobre", "espada_bronze", "espada_ferro"].any(func(e: String) -> bool: return feito.call("fabricou:" + e) or d.has("fabricou:" + e))
	if espada and Relogio.dia() >= DIAS_DE_LOBO:
		d["matou:lobo"] = 1
	if Jogo.covil != null and Jogo.covil.volta_em > 0.0 or feito.call("fabricou:pele") or d.has("extraiu:couro_ogro"):  # pele só se corta do couro dele
		d["matou:ogro"] = 1
	if Jogo.tocas != null:
		d["matou:goblin"] = Jogo.tocas.lista.reduce(func(n: int, t: Tocas.Toca) -> int: return n + t.quantos - t.vivos, 0)
	if ["", "_controle", "_tecla"].any(func(jeito: String) -> bool: return feito.call("dica:defender" + jeito)):
		d["defendeu"] = 1
		if feito.call("dica:aparar"):
			d["aparou"] = 1

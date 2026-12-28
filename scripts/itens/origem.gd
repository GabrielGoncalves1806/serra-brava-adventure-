extends RefCounted
class_name Origem
# De quem vem o que se ganha lutando: o Diário ao contrário. Só lê as tabelas de quem solta (Animal.ESPECIES, data/masmorras.json, data/saque.json).
# Antes de vencer, a `pista` de quem solta, que nunca diz o nome; depois, o nome e a chance.

const ATE := 3  # quantos nomes cabem numa ficha

static var _tabela := {}   # item -> [{quem: espécie, bau: sai do baú da dungeon dele, n, chance, quanto: a chance escrita}]
static var _livres := {}   # o que se acha, se cava, se planta ou se faz sem lutar

static func de(id: StringName) -> Array:
	if _tabela.is_empty():
		_ler()
	return _tabela.get(String(id), [])

static func pista(o: Dictionary) -> String:
	return Dados.masmorra(o["quem"].trim_prefix("chefe_"))["pista"] if o["bau"] else Animal.linha(o["quem"])["pista"]

static func nome(o: Dictionary) -> String:
	return Animal.linha(o["quem"])["chefe"] if o["quem"].begins_with("chefe_") else CadernoDeBichos.nome(o["quem"])

# [{texto, quanto}]: quem a pessoa já venceu, e a pista de um que falta (`quanto` vazio).
static func linhas(id: StringName) -> Array:
	var sabe := de(id).filter(func(o: Dictionary) -> bool: return CadernoDeBichos.venceu(o["quem"]))
	sabe.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["chance"] * 100.0 + a["n"] > b["chance"] * 100.0 + b["n"])
	var lista := sabe.slice(0, ATE).map(func(o: Dictionary) -> Dictionary: return {"texto": nome(o), "quanto": o["quanto"]})
	if lista.size() < ATE:
		for o: Dictionary in de(id):
			if not CadernoDeBichos.venceu(o["quem"]):
				lista.append({"texto": pista(o), "quanto": ""})
				break
	return lista

# O mesmo numa frase: "Lobo (sempre 2), Coelho (sempre)", ou a pista.
static func frase(id: StringName) -> String:
	var lista := linhas(id)
	var nomes := lista.filter(func(l: Dictionary) -> bool: return l["quanto"] != "").map(func(l: Dictionary) -> String: return "%s (%s)" % [l["texto"], l["quanto"]])
	return ", ".join(nomes) if not nomes.is_empty() else ("" if lista.is_empty() else String(lista[0]["texto"]))

# Só se ganha lutando: não se acha no chão, não se cava, não se planta e nenhuma receita faz sem coisa de bicho.
static func so_de_briga(id: StringName) -> bool:
	return not de(id).is_empty() and not _livres.has(String(id))

static func _ler() -> void:
	for e: String in Animal.ESPECIES:
		_do_bicho(e, Animal.linha(e))
	for m: String in Dados.masmorras():
		var d := Dados.masmorra(m)
		if d.get("fora_do_jogo", false):
			continue
		var chefe := "chefe_" + m
		_do_bicho(chefe, {"carne": 0, "pele": 0, "solta": d["chefe"].get("solta", {})})
		for id: String in d["altar"]["raro"]:
			_por(id, chefe, d["altar"]["chance"], int(d["altar"]["raro"][id]), "na revanche, " + Raros.por_cento(d["altar"]["chance"]))
		for raridade: String in ["raro", "unico"]:
			for l: Array in Dados.saque(m)[raridade]:
				_por(l[0], chefe, 0.0, 1, "no baú dele", true)
	for id: String in _tabela:  # o certo primeiro; no mais, a ordem de ESPECIES, que começa pelo que se acha primeiro
		var certos: Array = _tabela[id].filter(func(o: Dictionary) -> bool: return o["chance"] == 1.0)
		_tabela[id] = certos + _tabela[id].filter(func(o: Dictionary) -> bool: return o["chance"] < 1.0)
	_ler_os_livres()

static func _do_bicho(e: String, info: Dictionary) -> void:
	var certo := {"carne": info["carne"], "pele": info["pele"]}
	certo.merge(info.get("solta", {}))
	for id: String in certo:
		if certo[id] > 0:
			_por(id, e, 1.0, int(certo[id]), "sempre" if certo[id] == 1 else "sempre %d" % certo[id])
	var saco: Array = info.get("sorteia", [])
	for id: String in saco:
		var chance := snappedf(float(saco.count(id)) / saco.size(), 0.01)
		_por(id, e, chance, 1, Raros.por_cento(chance))
	for id: String in info.get("raros", {}):
		_por(id, e, info["raros"][id], 1, Raros.por_cento(info["raros"][id]))
	if info.has("so_dele"):
		_por(info["so_dele"], e, info["depois"], 1, "na 1ª vez" + ("" if info["depois"] == 0.0 else ", depois " + Raros.por_cento(info["depois"])))
	if e == "golem":  # o minério da pedra em que ele se finge
		for id: String in Golem.MINERIOS.values():
			_por(id, e, 1.0 / Golem.MINERIOS.size(), Golem.QUANTO_SOLTA, "às vezes %d" % Golem.QUANTO_SOLTA)

static func _por(id: String, quem: String, chance: float, n: int, quanto: String, bau := false) -> void:
	var ja: Array = _tabela.get_or_add(id, [])
	if not ja.any(func(o: Dictionary) -> bool: return o["quem"] == quem):
		ja.append({"quem": quem, "bau": bau, "n": n, "chance": chance, "quanto": quanto})

static func _ler_os_livres() -> void:
	var tem := ["fruta", "peixe"]
	for t: Dictionary in ObjetoMundo.TIPOS.values():
		tem += t.get("solta", {}).keys() + [t.get("pega", ""), t.get("muda", "")]
	for b: Array in Acoes.BLOCOS.values():
		tem.append(String(b[1]))
	for cultura: String in Dados.const_("colheita"):
		tem += [cultura, "semente_" + cultura]
	for id: String in tem:
		_livres[id] = true
	var mudou := true
	while mudou:
		mudou = false
		for r: Dictionary in Dados.receitas_arr:
			if not _livres.has(r["saida"]) and r["custo"].keys().all(func(id: String) -> bool: return _livres.has(id)):
				_livres[r["saida"]] = true
				mudou = true

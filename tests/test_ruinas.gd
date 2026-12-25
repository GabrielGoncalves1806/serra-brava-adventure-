extends RefCounted
# As ruínas (tarefa E1): cinco por ilha, cada uma no seu bioma, com o que achar dentro.

const SEMENTES := [1, 2, 777, 12345, 99147, 99999]
const TAM := Mundo.TAM.x
const M := Mundo.MEIO
const ONDE := {"circulo": Terreno.Bioma.CAMPO, "casa": Terreno.Bioma.MATA, "torre": Terreno.Bioma.SERRA, "templo": Terreno.Bioma.PANTANO}

func test_cinco_por_ilha_no_bioma_certo() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		var tipos := t.ruinas.lista.map(func(r: Dictionary) -> String: return r["tipo"])
		tipos.sort()
		var ok := tipos == ["acampamento", "casa", "circulo", "templo", "torre"]
		for r: Dictionary in t.ruinas.lista:
			var p: Vector3i = r["pos"]
			var longe := Vector2(p.x - M, p.z - M).length()
			ok = ok and t.topo[p.x + p.z * TAM] == p.y - 1 and longe > 22 + r["raio"] * 0.5
			ok = ok and (not ONDE.has(r["tipo"]) or t.bioma[p.x + p.z * TAM] == ONDE[r["tipo"]])
			ok = ok and (r["tipo"] != "acampamento" or longe > 60)
			for b: Dictionary in t.cavernas.bocas:
				ok = ok and Vector2(b["pos"].x - p.x, b["pos"].z - p.z).length() > 10
			for outra: Dictionary in t.ruinas.lista:
				ok = ok and (outra == r or Vector2(outra["pos"].x - p.x, outra["pos"].z - p.z).length() > 18)
		if not ok:
			print("Semente ", semente, ": ", t.ruinas.lista)
			certo = false
	return certo

# Seis páginas, uma de cada, e todas num lugar em que se chega a pé.
func test_seis_paginas_alcancaveis() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		var blocos := Gerador.gerar(semente)
		var paginas := {}
		var cheio := {}
		for o: Dictionary in Gerador.objetos(semente, blocos):
			if o["tipo"] is String and String(o["tipo"]).begins_with("pagina_"):
				paginas[o["tipo"]] = o["pos"]
			elif o["tipo"] is String and int(ObjetoMundo.TIPOS[o["tipo"]].get("altura", 0)) > 0:
				cheio[Mundo.indice(o["pos"])] = true
		if paginas.size() != 6:
			print("Semente ", semente, ": páginas ", paginas.keys())
			certo = false
			continue
		var livre := func(i: int) -> bool: return blocos[i] == Mundo.Bloco.AR or blocos[i] == Mundo.Bloco.AGUA
		var area := TAM * TAM
		var visto := {M + M * TAM + (t.topo[M + M * TAM] + 1) * area: true}
		var fila := PackedInt32Array(visto.keys())
		var k := 0
		while k < fila.size():
			for d: int in [1, -1, TAM, -TAM]:
				for sobe: int in [0, area, -area]:
					var b := fila[k] + d + sobe
					if not visto.has(b) and b >= area and not cheio.has(b) and livre.call(b) and livre.call(b + area) and not livre.call(b - area):
						visto[b] = true
						fila.append(b)
			k += 1
		for nome: String in paginas:
			var p: Vector3i = paginas[nome]
			var perto := false
			for x in range(-2, 3):  # a mão alcança uns 3 m
				for z in range(-2, 3):
					for y in range(-2, 2):
						perto = perto or visto.has(Mundo.indice(p + Vector3i(x, y, z)))
			if not perto:
				print("Semente ", semente, ": ninguém chega na ", nome, " em ", p)
				certo = false
	return certo

func test_baus_so_no_mundo_novo_e_guardam_o_que_se_fez() -> bool:
	var arquivo := "user://save_ruinas_%d.json" % OS.get_process_id()
	Salvar.caminho = arquivo
	Jogo.semente = 777
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	var plano: Array = Terreno.da(777).ruinas.baus
	var certo := plano.size() == 4
	var primeiro: Vector3i = plano[0]["pos"]
	for b: Dictionary in plano:
		var e := Jogo.construcao.em(b["pos"])
		if e == null or e.tipo != "bau" or Jogo.fabrica.peca(e).conteudo().is_empty():
			print("sem baú em ", b["pos"])
			certo = false
	var bau: Bau = Jogo.fabrica.peca(Jogo.construcao.em(primeiro))
	for id: StringName in bau.conteudo():
		bau.tirar(id, 99)
	Jogo.construcao.quebrar(plano[1]["pos"])
	certo = certo and Salvar.salvar() == OK
	p.free()
	Jogo.semente = 0
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	certo = certo and Jogo.semente == 777 and Jogo.fabrica.peca(Jogo.construcao.em(primeiro)).conteudo().is_empty() and Jogo.construcao.em(plano[1]["pos"]) == null
	p.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(arquivo))
	Salvar.caminho = Salvar.antigo
	Jogo.semente = 0
	Jogo.tempo = 0.0
	return certo

func test_o_que_tem_dentro_existe_e_nao_pula_etapa() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		for b: Dictionary in Terreno.da(semente).ruinas.baus:
			for id: String in b["tem"]:
				if Dados.item(StringName(id)).is_empty() or Dados.item(StringName(id)).has("tool") or id in ["lampiao", "cristal", "motor", "gerador", "serraria", "roda_agua"]:
					print("baú com ", id)
					certo = false
	return certo

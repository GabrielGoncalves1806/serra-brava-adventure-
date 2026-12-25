extends RefCounted
# Veio pobre, normal e rico (tarefa K3): dá pra saber de longe, e quanto mais fundo melhor.

const SEMENTES := [1, 777, 12345, 99147, 99999]
const METAIS := ["cobre", "estanho", "ferro"]
const TAM := Mundo.TAM.x
const AREA := TAM * TAM

func test_o_que_da_e_o_tamanho() -> bool:
	var certo := true
	for m: String in METAIS:
		var quanto := []
		var alto := []
		var vida := []
		for r: String in ["_pobre", "", "_rico"]:
			var info: Dictionary = ObjetoMundo.TIPOS["veio_" + m + r]
			quanto.append(info["solta"][m])
			vida.append(info["vida"])
			alto.append(Modelos.malha("veio_" + m + r).get_aabb().size.y)
			certo = certo and info["tier"] == ObjetoMundo.TIPOS["veio_" + m]["tier"]
		if quanto != [2, 4, 9] or not (alto[0] < alto[1] * 0.8 and alto[1] * 1.2 < alto[2]) or not (vida[0] < vida[1] and vida[1] < vida[2]):
			print(m, ": dá ", quanto, ", altura ", alto, ", vida ", vida)
			certo = false
	return certo

func _nome(o: Dictionary) -> String:
	return Objetos.VEIOS[o["tipo"]] + o.get("riqueza", "") if o["tipo"] is int else String(o["tipo"])

func test_mais_fundo_mais_rico_e_mais_ferro() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var c := Terreno.da(semente).cavernas
		var ricos := [0, 0, 0]
		var ferro := [0, 0, 0]
		var total := [0, 0, 0]
		var fora_rico := 0
		var fora := 0
		var fora_pobre := 0
		for o: Dictionary in Gerador.objetos(semente, PackedByteArray()):
			var nome := _nome(o)
			if not nome.begins_with("veio_"):
				continue
			var i: int = o["pos"].x + o["pos"].z * TAM + o["pos"].y * AREA
			if o["tipo"] is int or not c.vazios.has(i):
				fora += 1
				fora_rico += 1 if nome.ends_with("_rico") else 0
				fora_pobre += 1 if nome.ends_with("_pobre") else 0
				continue
			var a: int = c.vazios[i]
			total[a] += 1
			ricos[a] += 1 if nome.ends_with("_rico") else 0
			ferro[a] += 1 if nome.contains("ferro") else 0
		var parte := func(n: Array, a: int) -> float: return n[a] / maxf(total[a], 1.0)
		if total.min() < 12 or fora_rico > 0 or fora_pobre < fora * 0.5 or not (parte.call(ricos, 0) < parte.call(ricos, 2) and parte.call(ferro, 0) < 0.05 and parte.call(ferro, 2) > 0.45):
			print("Semente ", semente, ": por andar ", total, " ricos ", ricos, " ferro ", ferro, "; na superfície ", fora, ", pobres ", fora_pobre, ", ricos ", fora_rico)
			certo = false
	return certo

# Veio é parede: nenhum pode entupir um túnel. Anda tudo de novo, agora desviando deles.
func test_veio_nao_entope_tunel() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var c := Terreno.da(semente).cavernas
		var cheio := {}
		for o: Dictionary in Gerador.objetos(semente, PackedByteArray()):
			if o["tipo"] is String and int(ObjetoMundo.TIPOS[o["tipo"]].get("altura", 0)) > 0:
				cheio[o["pos"].x + o["pos"].z * TAM + o["pos"].y * AREA] = true
		var onde := {}
		for p in c.pisos:
			var i := p.x + p.z * TAM + p.y * AREA
			if not cheio.has(i):
				onde[i] = true
		var comeco := -1
		for i: int in onde:
			if c.vazios[i] == 0:
				comeco = i
				break
		var melhor := 0
		var visto_total := {}
		for i: int in onde:  # o maior pedaço ligado
			if visto_total.has(i):
				continue
			var fila := [i]
			var n := 0
			visto_total[i] = true
			while not fila.is_empty():
				var a: int = fila.pop_back()
				n += 1
				for d: int in [1, -1, TAM, -TAM]:
					for sobe: int in [0, AREA, -AREA]:
						if onde.has(a + d + sobe) and not visto_total.has(a + d + sobe):
							visto_total[a + d + sobe] = true
							fila.append(a + d + sobe)
			melhor = maxi(melhor, n)
		if melhor < onde.size() * 0.95:
			print("Semente ", semente, ": o maior pedaço ligado tem ", melhor, " de ", onde.size())
			certo = false
	return certo

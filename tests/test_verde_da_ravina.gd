extends RefCounted
# O que veste a parede da ravina (tarefa T5): nada solto no ar, nada na frente de quem anda na trilha, a bica cai livre até o fundo, e o peso cabe no celular.

const LIMITE := 30000   # triângulos, a ravina inteira

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func test_tudo_tem_apoio_e_cabe_no_celular() -> bool:
	var certo := []
	for semente: int in [77, 4021, 991]:
		var r := Ravina.new(Vector2i(400, 400), semente * 0.01, 78, semente)
		var terra := _Terra.new()
		r.salas = SalasDaRavina.escolher(r, terra, func(_c: Vector2i) -> bool: return true)
		var o := r.obra(terra)
		var blocos: Dictionary = o["blocos"]
		var bloco := func(p: Vector3i) -> int: return blocos.get(p, terra.linha(p.x, p.y, p.z, 1)[0])
		var soltos := 0
		var conta := 0
		var tipos := {}
		for e: Array in o["verde"]:
			soltos += 1 if bloco.call(e[2]) in [Mundo.Bloco.AR, Mundo.Bloco.AGUA] or bloco.call(e[1]) != Mundo.Bloco.AR else 0
			var pesa := VerdeDaRavina.molde(e[0], posmod(hash(e[1]), VerdeDaRavina.JEITOS[e[0]])).pontos.size() / 3
			conta += pesa
			tipos[e[0]] = tipos.get(e[0], 0) + pesa
		certo.append_array([soltos == 0, conta < LIMITE, tipos.size() == 5])
		# terra só onde era pedra, perto do alto, e nunca no chão da trilha
		var linguas := 0
		for p: Vector3i in blocos:
			if blocos[p] == Mundo.Bloco.TERRA and p.y < 34 and bloco.call(p + Vector3i.UP) != Mundo.Bloco.AR:
				linguas += 1
		certo.append(linguas > 60)
		certo.append(o.has("bica"))
		if o.has("bica"):
			var boca: Vector3i = o["bica"]["boca"]
			var n := 0
			while bloco.call(boca + Vector3i.DOWN * n) == Mundo.Bloco.AR:
				n += 1
			certo.append_array([n >= 18, not range(n).any(func(k: int) -> bool: return r.na_trilha(boca + Vector3i.DOWN * k)), bloco.call(boca - (o["bica"]["pra"] as Vector3i)) == Mundo.Bloco.AR])
		certo.append(r.da_pra_subir(terra))
		if certo.has(false):
			print("   ", semente, " soltos ", soltos, " triângulos ", conta, " por tipo ", tipos, " línguas ", linguas, " bica ", o.get("bica", {}).get("boca"))
	return _deu(certo)

# Terra de três blocos em cima da rocha, até o y 36.
class _Terra:
	func nasceu(_x: int, _z: int) -> int:
		return 36

	func linha(_x: int, y: int, _z: int, n: int) -> PackedByteArray:
		var l := PackedByteArray()
		for k in n:
			l.append(Mundo.Bloco.AR if y > 36 else Mundo.Bloco.TERRA if y > 33 else Mundo.Bloco.PEDRA)
		return l

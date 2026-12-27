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
			var pecas := Malha.new()
			var musgo := Malha.new()
			VerdeDaRavina.por(e, Vector3.ZERO, pecas, musgo, func(p: Vector3i) -> bool: return not bloco.call(p) in [Mundo.Bloco.AR, Mundo.Bloco.AGUA])
			var pesa := pecas.pontos().size() / 3 + musgo.pontos().size() / 2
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

# O musgo da parede vai um pouco além do bloco dele: só se do lado a parede continua no mesmo plano. Senão ficava pendurado no ar ou entrava na pedra (tarefa T9).
func test_o_musgo_nao_sai_da_pedra() -> bool:
	var parede := {}
	for x in range(-1, 2):
		for y in range(-1, 2):
			parede[Vector3i(10 + x, 10 + y, 5)] = true
	parede.erase(Vector3i(11, 10, 5))    # à direita, a parede acaba
	parede[Vector3i(10, 11, 6)] = true   # em cima, uma pedra vem pra frente
	parede.erase(Vector3i(9, 9, 5))      # e falta a do canto de baixo
	var solido := func(p: Vector3i) -> bool: return parede.has(p)
	var musgo := Malha.new()
	VerdeDaRavina.por([VerdeDaRavina.MUSGO, Vector3i(10, 10, 6), Vector3i(10, 10, 5), Transform3D()], Vector3.ZERO, Malha.new(), musgo, solido)
	var certo := [musgo.pontos().size() == 4]
	var caixa := AABB(musgo.pontos()[0], Vector3.ZERO)
	for p in musgo.pontos():
		caixa = caixa.expand(p)
	certo.append_array([is_equal_approx(caixa.end.x, 11.0), is_equal_approx(caixa.end.y, 11.0), is_equal_approx(caixa.position.y, 10.0), caixa.position.x < 9.9])
	certo.append(caixa.position.z > 6.0 and caixa.position.z < 6.03)
	return _deu(certo, "%s" % caixa)

# Terra de três blocos em cima da rocha, até o y 36.
class _Terra:
	func nasceu(_x: int, _z: int) -> int:
		return 36

	func linha(_x: int, y: int, _z: int, n: int) -> PackedByteArray:
		var l := PackedByteArray()
		for k in n:
			l.append(Mundo.Bloco.AR if y > 36 else Mundo.Bloco.TERRA if y > 33 else Mundo.Bloco.PEDRA)
		return l

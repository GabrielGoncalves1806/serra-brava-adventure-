extends RefCounted

func test_parado_andando_e_golpe_sao_diferentes() -> bool:
	var b := Boneco.new()
	b.montar()
	for i in 30:
		b.animar(1 / 60.0, false, false, 0.0)
	var parado := absf(b.pernas[0].rotation.x)
	var abertura := {}
	for correndo in [false, true]:
		abertura[correndo] = 0.0
		for i in 120:
			b.animar(1 / 60.0, true, correndo, 0.0)
			abertura[correndo] = maxf(abertura[correndo], absf(b.pernas[0].rotation.x))
	b.animar(1 / 60.0, false, false, 0.6)
	var levantou := b.bracos[1].rotation.x < -1.5
	b.equipar(&"machado1")
	var equipou := b.ferramenta.mesh != null
	b.equipar(&"")
	equipou = equipou and b.ferramenta.mesh == null
	b.free()
	return parado < 0.05 and abertura[false] > 0.4 and abertura[true] > abertura[false] + 0.2 and levantou and equipou

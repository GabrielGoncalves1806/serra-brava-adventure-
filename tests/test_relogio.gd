extends RefCounted
# Um dia tem 240 s. A noite vai de 65% a 98% dele.

func test_periodos_e_noite() -> bool:
	var certo := true
	for caso: Array in [
		[0.0, 1, false, "Amanhecer"], [60.0, 1, false, "De dia"], [150.0, 1, false, "Entardecer"],
		[157.0, 1, true, "Noite"], [230.0, 1, true, "Noite"], [237.0, 1, false, "Amanhecer"], [240.0, 2, false, "Amanhecer"], [640.0, 3, true, "Noite"],
	]:
		Jogo.tempo = caso[0]
		if Relogio.dia() != caso[1] or Relogio.e_noite() != caso[2] or Relogio.periodo() != caso[3]:
			print(caso, " veio dia ", Relogio.dia(), ", noite ", Relogio.e_noite(), ", ", Relogio.periodo())
			certo = false
	Jogo.tempo = 0.0
	return certo

# Virou o dia jogando: avisa uma vez. Pulou no tempo (carregar save): não avisa.
func test_avisa_so_quando_vira() -> bool:
	var dias := []
	var ouvir := func(d: int) -> void: dias.append(d)
	Eventos.dia_mudou.connect(ouvir)
	var r := Relogio.new()
	Jogo.tempo = 239.0
	r._process(0.0)
	Jogo.tempo = 239.9
	r._process(0.0)
	Jogo.tempo = 240.1
	r._process(0.0)
	Jogo.tempo = 241.0
	r._process(0.0)
	Jogo.tempo = 1500.0
	r._process(0.0)
	Jogo.tempo = 30.0
	r._process(0.0)
	Eventos.dia_mudou.disconnect(ouvir)
	r.free()
	Jogo.tempo = 0.0
	return dias == [2]

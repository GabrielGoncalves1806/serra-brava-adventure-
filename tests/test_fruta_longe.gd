extends RefCounted
# A fruta do arbusto some junto com a moita (tarefa J23): sozinha, de longe, ela boiava no ar.

func test_a_fruta_tem_o_alcance_da_moita() -> bool:
	var era := [ObjetoMundo.miudo_ate, ObjetoMundo.fundo_ate]
	var certo := []
	for enterrado: bool in [false, true]:
		ObjetoMundo.miudo_ate = 28.0
		ObjetoMundo.fundo_ate = 30.0
		var o := ObjetoMundo.new()
		o.enterrado = enterrado
		o.configurar("arbusto", Vector3i(3, 40, 3))
		certo.append_array([o._corpo.visibility_range_end == (30.0 if enterrado else 28.0), o._frutas.visibility_range_end == o._corpo.visibility_range_end])   # assim que nasce
		ObjetoMundo.miudo_ate = 85.0
		ObjetoMundo.fundo_ate = 0.0
		o.ajustar_alcance()                                                                 # mudou a qualidade
		certo.append_array([o._corpo.visibility_range_end == 85.0, o._frutas.visibility_range_end == 85.0])
		o.free()
	ObjetoMundo.miudo_ate = era[0]
	ObjetoMundo.fundo_ate = era[1]
	if certo.has(false):
		push_error(str(certo))
	return not certo.has(false)

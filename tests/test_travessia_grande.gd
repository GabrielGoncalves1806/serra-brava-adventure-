extends RefCounted
# A maior das ilhas, que é a que mais demora: ir de um canto do mundo a outro de uma vez (tarefa A27): a ilha de lá se levanta antes, o chão está montado e na cor certa quando a tela abre, e ninguém cai nem apanha no caminho.

const Viajante := preload("res://tests/viajante.gd")

var v := Viajante.new()

func test_a_terra_grande_que_ainda_nao_existe() -> bool:
	v.abrir()
	var casa := v.j.corpo.position
	var certo := []
	for id: String in ["grande"]:
		var onde := v.pe_em(id)
		certo.append(not Jogo.arquipelago.prontas.has(id))
		certo.append_array(await v.ir(onde))
		certo.append_array([Jogo.arquipelago.prontas.has(id), Ilhas.em(v.j.corpo.position).get("id") == id])
	certo.append_array(await v.ir(casa))
	for k in 200:  # e quando o que ficou pra trás sai da memória, o de cá continua certo
		v.p.visao._process(0.016)
	certo.append_array(v.chao_certo())
	v.fechar()
	return v.diz(certo)

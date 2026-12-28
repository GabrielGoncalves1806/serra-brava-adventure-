extends RefCounted
# A névoa e a luz já são as de lá quando a tela abre (tarefa A27), sem passar devagar de um lugar pro outro.

const Viajante := preload("res://tests/viajante.gd")

var v := Viajante.new()

# De uma ilha pra outra sem passar em casa.
func test_o_ar_ja_e_o_de_la() -> bool:
	v.abrir()
	var clima: Clima = v.p._clima
	var onde := v.pe_em("outono")
	var certo := await v.ir(onde)
	certo.append(clima._bioma == Terreno.Bioma.OUTONO and absf(clima.nevoa_de - 34.0) < 1.0)
	certo.append_array(await v.ir(v.pe_em("canion")))
	certo.append(clima._bioma == Terreno.Bioma.CANION and absf(clima.nevoa_de - 45.0) < 1.0)
	v.fechar()
	return v.diz(certo)

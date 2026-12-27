extends RefCounted
# A neblina onde a vista é curta (tarefas O12 e O14): ela fecha só até o tom da silhueta de trás, em casa e fora. Onde a vista não encurta, nada muda.

const CASA := Vector3(128, 40, 128)
const MAR := Vector3(400, 32, 128)

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _escolher(n: int) -> void:
	Opcoes.mudar("qualidade", n)
	Eventos.qualidade_mudou.emit()
	await _quadros(3)

func test_so_fecha_menos_onde_a_vista_e_curta() -> bool:
	var leve: float = Qualidade.NIVEIS[Qualidade.LEVE]["vista"]
	var tem := [Horizonte.fecha(leve, 185.0), Horizonte.fecha(INF, 185.0), Horizonte.fecha(leve, 42.0)]
	var certo: bool = tem == [Horizonte.AR, 1.0, 1.0] and Horizonte.AR < 0.7
	if not certo:
		print("Leve, Alta, caverna: ", tem)
	return certo

# O14: de dentro de casa, a serra que passa da vista curta está lá, na frente das ilhas de longe. Na Alta e na caverna, não.
func test_em_casa_a_silhueta_dela_aparece_so_com_a_vista_curta() -> bool:
	var leve: float = Qualidade.NIVEIS[Qualidade.LEVE]["vista"]
	var tem := []
	for caso: Array in [[CASA, leve, 185.0], [CASA, INF, 185.0], [CASA, leve, 42.0], [MAR, leve, 185.0], [MAR, INF, 185.0]]:
		tem.append(snappedf(Horizonte.da_de_casa(caso[0], Horizonte.fecha(caso[1], caso[2])), 0.01))
	var certo: bool = tem == [1.0, 0.0, 0.0, 1.0, 1.0]
	if not certo:
		print("casa na Leve, na Alta, na caverna; mar na Leve, na Alta: ", tem)
	return certo

# Entrando na mata, na neve ou na caverna, ela muda aos poucos: 1 m de ar nunca vale mais que 6%.
func test_muda_aos_poucos() -> bool:
	var pior := 0.0
	for nivel: Dictionary in Qualidade.NIVEIS:
		for ate in range(42, 185):
			pior = maxf(pior, absf(Horizonte.fecha(nivel["vista"], ate) - Horizonte.fecha(nivel["vista"], ate + 1)))
	if pior > 0.06:
		print("pulou ", pior)
	return pior <= 0.06

func test_no_jogo_a_neblina_e_a_silhueta_andam_juntas() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await _quadros(3)
	await _escolher(Qualidade.LEVE)
	var tem := [snappedf(p._ambiente.fog_density, 0.01)]
	p.set_process(false)  # a câmera vai pro mar sem levar o jogador
	p.jogador.camera_rig.set_process(false)
	p.jogador.camera_rig.camera.global_position = MAR
	p._process(0.0)
	tem.append(snappedf(p._ambiente.fog_density, 0.01))
	await _escolher(Qualidade.ALTA)
	p._process(0.0)
	tem.append(snappedf(p._ambiente.fog_density, 0.01))
	p.free()
	Opcoes.mudar("qualidade", -1)
	var certo: bool = tem == [snappedf(Horizonte.AR, 0.01), snappedf(Horizonte.AR, 0.01), 1.0]
	if not certo:
		print("em casa, no mar, no mar na Alta: ", tem)
	return certo

extends RefCounted
# A neblina onde a vista é curta (tarefa O12): fora de casa ela fecha só até o tom da silhueta de trás. Em casa, e onde a vista não encurta, nada muda.

const CASA := Vector3(128, 40, 128)
const MAR := Vector3(400, 32, 128)

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _escolher(n: int) -> void:
	Opcoes.mudar("qualidade", n)
	Eventos.qualidade_mudou.emit()
	await _quadros(3)

func test_so_fecha_menos_fora_de_casa_e_com_a_vista_curta() -> bool:
	var leve: float = Qualidade.NIVEIS[Qualidade.LEVE]["vista"]
	var tem := [Horizonte.fecha(CASA, leve, 185.0), Horizonte.fecha(MAR, leve, 185.0), Horizonte.fecha(MAR, INF, 185.0), Horizonte.fecha(MAR, leve, 42.0)]
	var certo: bool = tem == [1.0, Horizonte.AR, 1.0, 1.0] and Horizonte.AR < 0.7
	if not certo:
		print("casa, mar, mar na Alta, caverna: ", tem)
	return certo

# Saindo pro mar, ou entrando na mata e na neve de outra ilha, ela muda aos poucos: 1 m nunca vale mais que 6%.
func test_muda_aos_poucos() -> bool:
	var pior := 0.0
	for nivel: Dictionary in Qualidade.NIVEIS:
		for d in range(0, 400):
			pior = maxf(pior, absf(Horizonte.fecha(CASA + Vector3.RIGHT * d, nivel["vista"], 185.0) - Horizonte.fecha(CASA + Vector3.RIGHT * (d + 1), nivel["vista"], 185.0)))
		for ate in range(42, 185):
			pior = maxf(pior, absf(Horizonte.fecha(MAR, nivel["vista"], ate) - Horizonte.fecha(MAR, nivel["vista"], ate + 1)))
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
	var certo: bool = tem == [1.0, snappedf(Horizonte.AR, 0.01), 1.0]
	if not certo:
		print("em casa, no mar, no mar na Alta: ", tem)
	return certo

extends RefCounted
# Tocha presa só faz sombra onde o aparelho aguenta (L26).

func _luz(p: Vector3i) -> OmniLight3D:
	return Jogo.construcao.em(p).find_children("*", "OmniLight3D", true, false)[0]

# O8: a luz nasce longe da parede, em todos os lados, e a própria tocha não entra na sombra dela.
func test_a_luz_sai_da_parede_e_a_tocha_nao_se_tapa() -> bool:
	var certo := true
	for id: String in ["tocha", "lampiao"]:
		for dir in range(0, 8):
			var e := Estrutura.new()
			e.giro = dir
			e.configurar(id, Vector3i.ZERO)
			Engine.get_main_loop().root.add_child(e)
			var luz: OmniLight3D = e.find_children("*", "OmniLight3D", true, false)[0]
			var p := luz.global_position - Vector3(0.5, 0, 0.5)
			certo = certo and e._malha.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and p.y > 0.3 and p.y < 1.3
			if dir >= 4:
				var da_parede := 0.5 - p.dot(Vector3(Construcao.LADOS[dir - 4]))
				certo = certo and da_parede > (0.55 if id == "tocha" else 0.4) and da_parede < 0.95
			else:
				certo = certo and Vector2(p.x, p.z).length() < 0.01
			if not certo:
				print(id, " ", dir, " ", p)
			e.free()
	return certo

func test_leve_sem_sombra_e_troca_na_hora() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	for x in range(60, 68):
		Jogo.mundo.definir_bloco(Vector3i(x, 44, 62), Mundo.Bloco.TERRA)
	var certo := true
	p.desenhar_com(Qualidade.NIVEIS[Qualidade.ALTA])
	Jogo.construcao.colocar(&"tocha", Vector3i(61, 45, 62), 0)
	certo = certo and _luz(Vector3i(61, 45, 62)).shadow_enabled
	p.desenhar_com(Qualidade.NIVEIS[Qualidade.LEVE])
	Jogo.construcao.colocar(&"lampiao", Vector3i(63, 45, 62), 0)
	certo = certo and not _luz(Vector3i(61, 45, 62)).shadow_enabled and not _luz(Vector3i(63, 45, 62)).shadow_enabled
	p.desenhar_com(Qualidade.NIVEIS[Qualidade.MEDIA])
	certo = certo and Fogo.sombra == Fogo.Sombras.PERTO
	p.desenhar_com(Qualidade.NIVEIS[Qualidade.ALTA])
	certo = certo and _luz(Vector3i(61, 45, 62)).shadow_enabled and _luz(Vector3i(63, 45, 62)).shadow_enabled
	p.free()
	return certo

# O15: com a lente colada, o boneco some da tela. A sombra dele no sol fica; a da tocha some junto, senão é um vulto na parede sem ninguém.
func test_quem_some_da_tela_nao_faz_sombra_na_tocha() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	p.jogador.set_process(false)
	var b := p.jogador.boneco
	var tocha := Fogo.de_parede("tocha")
	var fio := MeshInstance3D.new()  # o que nunca fez sombra não passa a fazer
	fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(fio)
	var pecas := b.find_children("*", "GeometryInstance3D", true, false)
	var certo := []
	for camada: int in [1, Mundo.SEM_SOL]:
		for g: GeometryInstance3D in pecas:
			g.layers = camada
		for vez in 2:  # todo quadro, enquanto some
			b.so_sombra(true)
		certo.append(pecas.all(func(g: GeometryInstance3D) -> bool: return g.layers & tocha._luz.shadow_caster_mask == 0))
		certo.append(pecas.all(func(g: GeometryInstance3D) -> bool: return (g.layers & p._sol.shadow_caster_mask != 0) == (camada == 1 and g != fio)))
		b.so_sombra(false)
		certo.append(pecas.all(func(g: GeometryInstance3D) -> bool: return g.layers == camada) and fio.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	certo.append(tocha._luz.shadow_caster_mask & (1 | Mundo.SEM_SOL) == (1 | Mundo.SEM_SOL))  # o resto segue fazendo, também na caverna
	tocha.free()
	p.free()
	if certo.has(false):
		print(certo)
	return not certo.has(false)

# A luz da tocha não olha o alcance de quem só se desenha de longe: esse não pode fazer sombra (a árvore oca de longe riscava a porta dela).
func test_o_que_so_se_ve_de_longe_nao_faz_sombra() -> bool:
	var errados := []
	for pasta: String in ["res://scripts/sistemas/", "res://scripts/mundo/"]:
		for nome in DirAccess.get_files_at(pasta):
			if not nome.ends_with(".gd"):
				continue
			var texto := FileAccess.get_file_as_string(pasta + nome)
			for linha in texto.split("\n"):
				var quem := linha.strip_edges().get_slice(".", 0)
				if ".visibility_range_begin = " in linha and not (quem + ".cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF") in texto:
					errados.append(nome + ": " + quem)
	if not errados.is_empty():
		print(errados)
	return errados.is_empty()

# ---------- quem faz a sombra (tarefa O16) ----------

# Uma fila de tochas, sem jogo aberto.
func _fila(onde: Array) -> Array:
	return onde.map(func(x: float) -> Fogo:
		var f := Fogo.de_parede("tocha")
		Engine.get_main_loop().root.add_child(f)
		f.position.x = x
		return f)

func test_so_troca_de_dona_com_folga() -> bool:
	var fila := _fila([0.0, 10.0])
	var certo := [Fogo.mais_perto(Vector3(2, 0, 0), fila, null) == fila[0], Fogo.mais_perto(Vector3.ZERO, [], null) == null]
	var trocas := 0
	var dona: Fogo = fila[0]
	for passo in 400:  # indo e vindo no meio do caminho
		var x := 5.0 + 0.6 * sin(passo * 0.7)
		var nova := Fogo.mais_perto(Vector3(x, 0, 0), fila, dona)
		trocas += int(nova != dona)
		dona = nova
	certo.append(trocas == 0)
	certo.append(Fogo.mais_perto(Vector3(7, 0, 0), fila, fila[0]) == fila[1] and Fogo.mais_perto(Vector3(3, 0, 0), fila, fila[1]) == fila[0])
	for f: Fogo in fila:
		f.free()
	if certo.has(false):
		print(certo, " trocas ", trocas)
	return not certo.has(false)

func test_so_a_mais_perto_e_sem_pulo() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	p.jogador.set_physics_process(false)
	Fogo.mudar_sombra(Fogo.Sombras.PERTO)
	var de := p.jogador.corpo.position
	var fila := _fila([de.x, de.x + 12.0, de.x + 24.0])
	for f: Fogo in fila:
		f.position = Vector3(f.position.x, de.y, de.z)
	var certo := []
	var pulo := 0.0
	var antes := [0.0, 0.0, 0.0]
	for passo in 240:
		p.jogador.corpo.position.x = de.x + clampf((passo - 80) * 0.15, 0.0, 12.0)
		for f: Fogo in fila:
			f._process(1.0 / 60.0)
		await Engine.get_main_loop().process_frame
		var agora: Array = fila.map(func(f: Fogo) -> float: return f._luz.shadow_opacity if f._luz.shadow_enabled else 0.0)
		for k in 3:
			pulo = maxf(pulo, absf(agora[k] - antes[k]))
		antes = agora
		if passo == 79:
			certo.append(is_equal_approx(agora[0], 0.6) and agora[1] == 0.0 and agora[2] == 0.0)
	certo.append(antes[0] == 0.0 and is_equal_approx(antes[1], 0.6) and antes[2] == 0.0)
	certo.append(pulo < 0.05)
	fila[1].free()  # arrancaram a dona: outra assume
	fila.remove_at(1)
	for passo in 80:
		for f: Fogo in fila:
			f._process(1.0 / 60.0)
		await Engine.get_main_loop().process_frame
	certo.append(fila.filter(func(f: Fogo) -> bool: return f._luz.shadow_enabled).size() == 1)
	Fogo.mudar_sombra(Fogo.Sombras.TODAS)
	Fogo._dona = null
	Fogo.mudar_sombra(Fogo.Sombras.PERTO)  # pelo menu, com o jogo parado: ela já aparece
	certo.append(fila.filter(func(f: Fogo) -> bool: return f._luz.shadow_enabled and is_equal_approx(f._luz.shadow_opacity, 0.6)).size() == 1)
	Fogo.mudar_sombra(Fogo.Sombras.SEM)
	certo.append(fila.all(func(f: Fogo) -> bool: return not f._luz.shadow_enabled))
	Fogo.mudar_sombra(Fogo.Sombras.TODAS)
	certo.append(fila.all(func(f: Fogo) -> bool: return f._luz.shadow_enabled and is_equal_approx(f._luz.shadow_opacity, 0.45)))
	for f: Fogo in fila:
		f.free()
	p.free()
	if certo.has(false):
		print(certo, " pulo ", pulo)
	return not certo.has(false)

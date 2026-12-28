extends RefCounted
# O dragão no salão de prova (tarefas L126, L128 e L135): os golpes avisados, o fogo que derrete a coluna, e o teto que é a única coisa que racha a escama dele.

const Salao := preload("res://tests/salao_do_dragao.gd")
const NO_CHAO := [["parado", 0], ["ruge", 0], ["dorme", 0], ["sopro", 1], ["sopro", 2], ["sopro", 3], ["mordida", 1], ["mordida", 2], ["mordida", 3], ["rabada", 1], ["rabada", 2], ["rabada", 3], ["soterrado", 3], ["pouso", 3]]

var t := Salao.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

# Onde está a pele nesta pose, um ponto sim, outros não: osso -> o mais baixo dos pontos que são dele.
func _fundo(c: CorpoDeDragao) -> Dictionary:
	var tudo := c.corpo.pele.mesh.surface_get_arrays(0)
	var pontos: PackedVector3Array = tudo[Mesh.ARRAY_VERTEX]
	var dela: PackedFloat32Array = tudo[Mesh.ARRAY_CUSTOM0]
	var nomes := c.corpo.nomes()
	var giros := nomes.map(func(qual: String) -> Transform3D: return c.corpo.agora(qual) * Transform3D(Basis.IDENTITY, -c.corpo.casa(qual)))
	var fundo := {}
	for v in range(0, pontos.size(), 5):
		var onde := Vector3.ZERO
		for k in range(v * 4, v * 4 + 4):
			onde += giros[int(dela[k])] * pontos[v] * (fposmod(dela[k], 1.0) / 0.998)
		var dono: String = nomes[int(dela[v * 4])]
		fundo[dono] = minf(fundo.get(dono, INF), onde.y)
	return fundo

# Em pose nenhuma ele afunda no chão, nem fica com pata no ar.
func test_as_poses_pisam_no_chao() -> bool:
	var certo := true
	for caso: Array in NO_CHAO:
		for p: float in [0.05, 0.5, 0.95]:
			var pai := Node3D.new()
			var c := CorpoDeDragao.new()
			c.montar(pai)
			c.saltar(caso[0], caso[1], p, 0.7)
			c.vestir(0.0, 0.0)
			var fundo := _fundo(c)
			var baixo: float = fundo.values().min()
			var pata: float = [fundo["dedos_e"], fundo["dedos_d"], fundo["dedos_pe_e"], fundo["dedos_pe_d"]].max()
			if baixo < -0.12 or pata > 0.12 and not (caso[0] == "rabada" and caso[1] == 2):
				print(caso, " em ", p, ": o mais baixo está em ", snappedf(baixo, 0.01), " (", fundo.find_key(baixo), ") e a pata mais alta em ", snappedf(pata, 0.01))
				certo = false
			pai.free()
	return certo

# Andando reto, em curva e parando: pata no chão não sai do lugar, e a perna chega onde ela pisa.
func test_a_pata_planta_e_nao_escorrega() -> bool:
	var pai := Node3D.new()
	var c := CorpoDeDragao.new()
	c.montar(pai)
	var quieto := Ataque.new(null)
	var pior := 0.0
	var falta := 0.0
	var antes := {}
	for k in 60 * 7:
		var anda := 3.4 if k < 200 else 1.4 if k < 330 else 0.0
		pai.rotation.y += 0.02 if k > 100 and k < 300 else 0.0
		var v := pai.basis.z * anda
		pai.position += v / 60.0
		c.onde = pai.transform
		c.passar(quieto, "", v, Vector3.ZERO, 1.0 / 60.0)
		c.vestir(0.0, 0.0)
		for nome: String in c._patas:
			var q: CorpoDeDragao.Pata = c._patas[nome]
			var ponta := pai.transform * c.corpo.agora(q.osso[2]).origin
			if q.p >= 1.0:
				falta = maxf(falta, Vector2(ponta.x - q.planta.x, ponta.z - q.planta.z).distance_to(Vector2.ZERO) - Vector2(c.corpo.casa(q.osso[2]).x - q.casa.x, c.corpo.casa(q.osso[2]).z - q.casa.z).length())
				if antes.has(nome):
					pior = maxf(pior, antes[nome].distance_to(ponta))
				antes[nome] = ponta
			else:
				antes.erase(nome)
	var certo := [pior < 0.02, falta < 0.06, c.pisou > 16, c._patas.values().all(func(q: CorpoDeDragao.Pata) -> bool: return q.p >= 1.0)]
	pai.free()
	return _deu(certo, "escorrega %.3f, falta %.3f, pisou %d" % [pior, falta, c.pisou])

# Junta a mais não é desenho a mais: ele inteiro é uma malha, com um material.
func test_ele_e_um_desenho_so() -> bool:
	var pai := Node3D.new()
	var c := CorpoDeDragao.new()
	c.montar(pai)
	var malhas := pai.find_children("*", "MeshInstance3D", true, false)
	var certo := [malhas.size() == 1, malhas[0].mesh.get_surface_count() == 1, c.corpo.nomes().size() >= 45, malhas[0].mesh.surface_get_array_len(0) <= 24000]
	pai.free()
	return _deu(certo)

func test_nenhum_golpe_abre_a_escama() -> bool:
	t.montar_salao(5, Vector3(0, 0, 4.4))
	t.por_dragao(Vector3(0, 0, 0))
	var ordem := []
	var certo := []
	for vez in 4:
		certo.append(t.passar(12.0, func() -> bool: return t.dragao.ataque.fase == Ataque.Fase.AVISA) < INF)
		ordem.append(t.dragao.golpe_atual)
		t.j.status.vida = 100.0
		t.por_pessoa(t.dragao.corpo.position - t.no_ninho(Vector3.ZERO) + Vector3(0, 0, 4.4) * (1.0 if vez % 2 == 0 else -1.0))
		var vida := t.dragao.vida
		var abriu := t.passar(6.0, func() -> bool:
			t.dragao.apanhar(1.0, t.j.corpo.position)
			return t.dragao.ponto.aberto or not t.dragao.ataque.ativo())
		certo.append(abriu < INF and not t.dragao.ponto.aberto and t.dragao.vida == vida)
	certo.append(ordem.all(func(q: String) -> bool: return q in ["sopro", "mordida", "rabada"]))
	t.limpar()
	return _deu(certo, str(ordem))

# Atrás da coluna, com ele perto dela: o fogo para nela, ela derrete, o teto cai nele, e aí sim ele apanha.
func test_o_fogo_na_coluna_derruba_o_teto_nele() -> bool:
	t.montar_salao()
	var c := t.coluna(Vector3(0, 0, 8))
	var meio := c.meio() - t.no_ninho(Vector3.ZERO)
	t.por_pessoa(meio + Vector3(0, 0, 2.2))
	t.por_dragao(meio + Vector3(0, 0, -5.0))
	t.dragao._bater("sopro")
	var certo := [t.colunas().size() == 6, t.mundo.barra(c.celula)]
	certo.append(t.passar(6.0, func() -> bool: return t.dragao.ponto.aberto) < INF)
	certo.append_array([t.j.status.vida == 100.0, t.colunas().size() == 5, not t.mundo.barra(c.celula), t.dragao.golpe_atual == "soterrado"])
	var vida := t.dragao.vida
	t.dragao.apanhar(10.0, t.j.corpo.position)
	certo.append(t.dragao.vida == vida - 10.0)
	var aberto := t.passar(9.0, func() -> bool: return not t.dragao.ponto.aberto)
	certo.append(aberto > 4.0 and aberto < 6.0)
	t.dragao.apanhar(10.0, t.j.corpo.position)
	certo.append(t.dragao.vida == vida - 10.0)
	t.limpar()
	return _deu(certo, "aberto por %s" % aberto)

# O desenho conta a mesma história que o golpe (L128): o jato sai pra frente da boca, nunca anda pra trás, corre até onde queima e nem um passo além, e se apaga sozinho.
func test_o_jato_se_ve_ate_onde_ele_queima() -> bool:
	var certo := []
	for coluna_em: float in [INF, 5.7]:
		var fogo := SoproDeFogo.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(fogo)
		var boca := Vector3(0, 1.4, 3.4)
		var tinta: ShaderMaterial = fogo.material_override
		var saiu := 0.0
		var bom := true
		certo.append(not fogo.visible)
		for k in 75:
			var vai := minf(k / 75.0 * 17.0, coluna_em)
			fogo.passar(true, boca, Vector3.ZERO, Vector3.BACK, vai, 1.0 / 60.0, vai == coluna_em)
			var encosta: Vector3 = tinta.get_shader_parameter(&"encosta")
			bom = bom and fogo.visible and encosta.z > boca.z + 0.3 and fogo._saiu > saiu
			saiu = fogo._saiu
			if vai == coluna_em and k > 40:   # encosta na face dela, acima do chão
				bom = bom and is_equal_approx(encosta.z, coluna_em) and encosta.y > 0.8
			elif vai > 8.0:                   # corre no chão até onde o golpe chegou
				bom = bom and encosta.z < vai and is_equal_approx(fogo._total, (encosta - boca).length() + vai - encosta.z)
		certo.append(bom)
		for k in int(SoproDeFogo.FICA_S * 60.0) + 2:
			fogo.passar(false, boca, Vector3.ZERO, Vector3.BACK, 0.0, 1.0 / 60.0)
		certo.append(not fogo.visible)
		fogo.free()
	return _deu(certo)

# A faixa pintada diz a verdade desde o aviso (L135): com coluna na frente, ela acaba na coluna; sem coluna, vai até o fim. E quem está logo depois de onde ela acaba não se queima.
func test_a_faixa_acaba_na_coluna() -> bool:
	t.montar_salao()
	var c := t.coluna(Vector3(0, 0, 8))
	var meio := c.meio() - t.no_ninho(Vector3.ZERO)
	t.por_pessoa(meio + Vector3(0, 0, 2.2))
	t.por_dragao(meio + Vector3(0, 0, -7.0))
	t.dragao._bater("sopro")
	t.passar(4.0, func() -> bool: return t.dragao.ataque.fase == Ataque.Fase.AVISA and t.dragao.ataque.p > 0.5)
	var no_aviso := t.dragao.faixa_ate()
	t.passar(4.0, func() -> bool: return t.dragao._parou_em < INF)
	var certo := [no_aviso > 4.0, no_aviso < 7.0, absf(no_aviso - t.dragao._parou_em) < 0.4, absf(t.dragao.faixa_ate() - t.dragao._parou_em) < 0.01]
	t.passar(4.0, func() -> bool: return t.dragao.ataque.fase == Ataque.Fase.DESCANSA)
	certo.append(t.j.status.vida == 100.0)
	t.limpar()
	t.montar_salao(5, Vector3(3, 0, 6))
	t.por_dragao(Vector3(3, 0, -2))
	t.dragao._bater("sopro")
	t.passar(0.6)
	certo.append(t.dragao.faixa_ate() == float(t.dragao.dados()["golpes"]["sopro"]["alcance"]))
	t.limpar()
	return _deu(certo, "faixa no aviso %.2f" % no_aviso)

# Derretendo, ela afina no meio passo a passo, e no fim se parte: fica o toco no chão e o gelo no teto. O mesmo passo não se calcula duas vezes.
func test_a_coluna_afina_ate_partir() -> bool:
	var certo := []
	var antes := INF
	for passo in GeloDaColuna.PASSOS + 1:
		var malha := GeloDaColuna.desenho(9.0, passo)
		var cintura := 0.0
		var no_meio := 0
		for p: Vector3 in malha.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			no_meio += int(p.y > 1.5 and p.y < 7.0)
			if absf(p.y - 9.0 * 0.42) < 0.001:
				cintura = maxf(cintura, Vector2(p.x, p.z).length())
		certo.append(malha == GeloDaColuna.desenho(9.0, passo) and (no_meio == 0 if passo == GeloDaColuna.PASSOS else no_meio > 0))
		if passo < GeloDaColuna.PASSOS * 0.8:
			certo.append(cintura > 0.1 and cintura < antes)
			antes = cintura
	return _deu(certo)

# Longe da coluna ela derrete do mesmo jeito, e o teto cai à toa.
func test_de_longe_o_teto_cai_a_toa() -> bool:
	t.montar_salao()
	var c := t.coluna(Vector3(0, 0, 8))
	var meio := c.meio() - t.no_ninho(Vector3.ZERO)
	t.por_pessoa(meio + Vector3(0, 0, 2.2))
	t.por_dragao(meio + Vector3(0, 0, -ColunaDeGelo.PEGA - 2.0))
	t.dragao._bater("sopro")
	var certo := [t.passar(5.0, func() -> bool: return c.fase == ColunaDeGelo.Fase.SUMIDA) < INF, not t.dragao.ponto.aberto, t.j.status.vida == 100.0]
	t.limpar()
	return _deu(certo)

func test_o_fogo_pega_quem_fica_na_linha_e_uma_vez_so() -> bool:
	var certo := []
	for sai: bool in [false, true]:
		t.montar_salao(5, Vector3(3, 0, 6))
		t.por_dragao(Vector3(3, 0, -2))
		t.dragao._bater("sopro")
		t.passar(4.0, func() -> bool: return t.dragao.ataque.preso())
		if sai:
			t.por_pessoa(Vector3(5.6, 0, 6))
		t.passar(4.0, func() -> bool: return t.dragao.ataque.fase == Ataque.Fase.DESCANSA)
		certo.append(is_equal_approx(100.0 - t.j.status.vida, 0.0 if sai else t.dragao.dados()["golpes"]["sopro"]["dano"]))
		t.limpar()
	return _deu(certo)

# O frio faz outra coluna no lugar, e nunca em cima de alguém.
func test_a_coluna_volta() -> bool:
	t.montar_salao()
	t.dragao.atencao.fase = Atencao.Fase.CALMO
	var c := t.coluna(Vector3(0, 0, 8))
	var meio := c.meio() - t.no_ninho(Vector3.ZERO)
	t.por_dragao(Vector3(0, 0, -6))
	var vida := t.dragao.vida
	c.derreter(t.dragao)
	t.dragao.set_meta("parado", true)
	var certo := [t.passar(4.0, func() -> bool: return c.fase == ColunaDeGelo.Fase.SUMIDA) < INF]
	t.por_pessoa(meio)
	t.dragao.vida = 0.0  # só a coluna anda
	certo.append(t.passar(ColunaDeGelo.SUMIDA_S + 6.0, func() -> bool: return c.fase == ColunaDeGelo.Fase.INTEIRA) == INF)
	t.por_pessoa(meio + Vector3(0, 0, 5))
	certo.append(t.passar(ColunaDeGelo.SUMIDA_S + 6.0, func() -> bool: return c.fase == ColunaDeGelo.Fase.INTEIRA) < INF)
	certo.append_array([t.mundo.barra(c.celula), t.colunas().size() == 6])
	t.dragao.vida = vida
	t.limpar()
	return _deu(certo)

# Todo golpe tem saída: quem sai andando quando a mira trava, ou se afasta no aviso, não leva nada.
func test_todo_aviso_da_tempo() -> bool:
	var golpes: Dictionary = Animal.ESPECIES["dragao"]["golpes"]
	var certo := []
	var anda := 4.2
	for qual: String in ["sopro", "mordida", "rabada", "cospe", "pouso"]:
		var g: Dictionary = golpes[qual]
		var tempo: float = g["avisa"] - 0.4 + (g["bate"] * Ataque.CAI if g.has("raio") else 0.0)  # 0,4 s pra reagir
		var falta: float = (g["alcance"] - 3.2 if qual == "rabada" else g["raio"] if g.has("raio") else g["largura"] / 2.0) + Ataque.GENTE
		certo.append(tempo * anda >= falta)
		certo.append(g["avisa"] * Animal.ESPECIES["dragao"]["furia"]["avisa"] >= 0.9)  # e na fúria nenhum avisa menos que isto
	return _deu(certo)

# A coluna segura o jato, e quem está atrás não leva nada; mas o fogo dá a volta, e dali a pouco o chão queima quem ficou.
func test_atras_da_coluna_nao_se_mora() -> bool:
	t.montar_salao()
	var c := t.coluna(Vector3(0, 0, 8))
	var meio := c.meio() - t.no_ninho(Vector3.ZERO)
	t.por_pessoa(meio + Vector3(0, 0, 2.1))
	t.por_dragao(meio + Vector3(0, 0, -5.0))
	t.dragao._bater("sopro")
	t.passar(6.0, func() -> bool: return t.dragao.ataque.fase == Ataque.Fase.DESCANSA)
	var ali := ChaoEmChamas.acesos(t.mundo).filter(func(f: ChaoEmChamas) -> bool: return f._longe(t.j.corpo.position) < f.raio)
	var certo := [t.j.status.vida == 100.0, ali.size() == 1, not t.j.status.males.tem(&"fogo")]
	if ali.size() == 1:
		ali[0].passar(ChaoEmChamas.ACENDE_S - 0.05)
		certo.append(not t.j.status.males.tem(&"fogo"))
		ali[0].passar(0.1)
		certo.append(t.j.status.males.tem(&"fogo"))
	t.limpar()
	return _deu(certo)

# Do teto caído ele se levanta varrendo. Quem fica no peito leva; quem sai andando quando a escama fecha, não.
func test_ele_se_levanta_varrendo() -> bool:
	var certo := []
	var anda := Jogador.new()
	var a_pe := anda.velocidade_andar
	anda.free()
	for furia: bool in [false, true]:
		for colado: float in [1.5, 2.4, 3.2]:
			for sai: bool in [false, true]:
				t.montar_salao()
				t.por_dragao(Vector3.ZERO)
				t.por_pessoa(Vector3(0, 0, colado))
				t.dragao.furia = furia
				t.dragao.soterrar()
				certo.append(t.passar(8.0, func() -> bool: return not t.dragao.ponto.aberto) < INF)
				var demorou := t.passar(3.0, func() -> bool: return t.dragao.ataque.fase == Ataque.Fase.AVISA)
				certo.append_array([demorou < 0.4, t.dragao.golpe_atual == "rabada"])
				var ha := 0.0
				while t.dragao.ataque.armado() and ha < 4.0:
					ha += 1.0 / 60.0
					if sai and ha > 0.4:  # reage como gente ao aviso, e anda: sem correr nem rolar
						t.j.corpo.position.z += a_pe / 60.0
					t.passar(1.0 / 60.0)
				certo.append((t.j.status.vida == 100.0) == sai)
				if not certo[-1]:
					print("   fúria ", furia, ", a ", colado, " m, sai ", sai, ": vida ", t.j.status.vida)
				t.limpar()
	return _deu([not certo.has(false)])

# ---------- a segunda fase (tarefa L127) ----------
# Já voando, com a pessoa onde se quer; o dragão em cima do meio do ninho.
func _no_ar(pessoa: Vector3) -> void:
	t.montar_salao(5, pessoa)
	t.por_dragao(Vector3.ZERO)
	t.dragao.furia = true
	t.dragao._decolar()
	t.passar(3.0, func() -> bool: return t.dragao._alto >= Dragao.ALTURA)

func test_da_metade_da_vida_em_diante_ele_voa_e_pousa() -> bool:
	t.montar_salao(5, Vector3(0, 0, 5))
	t.por_dragao(Vector3.ZERO)
	t.dragao.ponto.aberto = true
	t.dragao.apanhar(t.dragao.vida_cheia() * 0.55, t.j.corpo.position)
	t.dragao.ponto.aberto = false
	var certo := [t.dragao.furia, t.dragao.proximo() == "voo"]
	certo.append(t.passar(12.0, func() -> bool: return t.dragao.voando and t.dragao._alto >= Dragao.ALTURA) < INF)
	var chao := t.no_ninho(Vector3.ZERO).y
	certo.append(absf(t.dragao.corpo.position.y - chao - Dragao.ALTURA) < 0.2)
	var golpes := []
	var era := [Ataque.Fase.NADA]
	var voou := t.passar(25.0, func() -> bool:
		t.j.status.vida = 100.0
		if t.dragao.ataque.fase == Ataque.Fase.AVISA and era[0] != Ataque.Fase.AVISA:
			golpes.append(t.dragao.golpe_atual)
		era[0] = t.dragao.ataque.fase
		return not t.dragao.voando and t.dragao.corpo.no_chao)
	certo.append_array([golpes == ["cospe", "cospe", "cospe", "pouso"], voou < 18.0, absf(t.dragao.corpo.position.y - chao) < 0.1])
	certo.append(t.passar(12.0, func() -> bool: return t.dragao.golpe_atual == "sopro") < INF)  # e a luta segue no chão
	t.limpar()
	return _deu(certo, "%s em %s" % [golpes, voou])

func test_o_fogo_e_o_pouso_de_cima_pegam_so_quem_fica() -> bool:
	var certo := []
	for qual: String in ["cospe", "pouso"]:
		for sai: bool in [false, true]:
			_no_ar(Vector3(3, 0, 3))
			t.dragao._bater_do_ar(qual)
			t.passar(4.0, func() -> bool: return t.dragao.ataque.preso())
			if sai:
				t.por_pessoa(Vector3(3, 0, 3) + Vector3(-1, 0, 1).normalized() * (float(t.dragao.ataque.golpe["raio"]) + 0.5))
			t.passar(4.0, func() -> bool: return t.dragao.ataque.fase == Ataque.Fase.DESCANSA)
			certo.append(is_equal_approx(100.0 - t.j.status.vida, 0.0 if sai else t.dragao.dados()["golpes"][qual]["dano"]))
			t.limpar()
	return _deu(certo)

# Do lado de uma coluna, o fogo de cima também a derrete; o teto derruba ele do céu, e a escama fica mais tempo aberta.
func test_o_teto_derruba_ele_do_ceu() -> bool:
	_no_ar(Vector3(0, 0, 5))
	var c := t.coluna(Vector3(0, 0, 8))
	var meio := c.meio() - t.no_ninho(Vector3.ZERO)
	t.por_pessoa(meio + Vector3(0, 0, -1.8))
	t.dragao._bater_do_ar("cospe")
	var certo := [t.passar(6.0, func() -> bool: return t.dragao.ponto.aberto) < INF, not t.dragao.voando, t.dragao.bateu]
	certo.append(t.passar(1.5, func() -> bool: return t.dragao.corpo.no_chao) < INF)
	var vida := t.dragao.vida
	t.dragao.apanhar(10.0, t.j.corpo.position)
	certo.append(t.dragao.vida == vida - 10.0)
	var aberto := t.passar(12.0, func() -> bool: return not t.dragao.ponto.aberto)
	certo.append(aberto > 4.6)
	t.limpar()
	return _deu(certo, "aberto por %s" % aberto)

# A pessoa desmaiou, a sala se esvaziou, e a coluna ainda estava derretendo.
func test_ele_some_enquanto_a_coluna_derrete() -> bool:
	t.montar_salao()
	var c := t.coluna(Vector3(0, 0, 8))
	c.derreter(t.dragao)
	t.passar(0.3)
	Jogo.fauna.bichos.erase(t.dragao)
	t.d.vivas.salas[Planta.CHEFE].bichos.clear()
	t.dragao.free()
	var certo := [t.passar(4.0, func() -> bool: return c.fase == ColunaDeGelo.Fase.SUMIDA) < INF]
	t.limpar()
	return _deu(certo)

extends PanelContainer
class_name Dicas
# Primeiros passos: uma dica por vez, que some quando a pessoa faz. Fica anotado na jornada, então não volta.

const OLHA_A_CADA := 0.3
const LONGE_DO_FOGO := 5.0
const DURA_MIN := 5.0    # s na tela; a comprida fica o tempo de ler
const DURA_MAX := 9.0
const VOLTA_S := 120.0   # a mesma só aparece de novo depois disto
const NO_ALTO := 8.0     # do topo da tela: é céu, longe da mira, do bicho e dos botões
const LARGURA := 560.0   # mais larga que isto, quebra em duas linhas; no dedo, LARGURA_NO_DEDO
const LARGURA_NO_DEDO := 440.0
const BORDA := 300.0     # o que as barras ocupam do lado esquerdo, pra dica não passar por cima
# id, texto no teclado, no controle, no dedo e, se for outro, no modo touch. {acao} vira a tecla que está valendo (Teclas.dizer).
# A condição de cada uma está em _cumpriu.
const PASSOS := [
	["andar", "{andar} anda, {correr} corre, {pular} pula, o mouse olha",
		"Os analógicos andam e olham. {o correr} corre, {o pular} pula",
		"O direcional anda, e na borda corre. Arraste pra olhar"],
	["catar", "Cate graveto, cipó e pedrinha com {o interagir}", "Cate graveto, cipó e pedrinha com {o interagir}",
		"Mire num graveto, cipó ou pedrinha e toque em Pegar", "Chegue perto e toque num graveto, cipó ou pedrinha"],
	["fabricar", "{inventario} abre a mochila. Fabrique um machado primitivo",
		"{inventario} abre a mochila. Fabrique um machado primitivo", "Abra a mochila e fabrique um machado primitivo"],
	["cortar", "Com o machado na mão, segure {o quebrar} numa árvore", "Com o machado na mão, segure {o quebrar} numa árvore",
		"Com o machado, mire numa árvore e segure Cortar", "Com o machado, segure o dedo numa árvore"],
	["fogueira", "Faça uma fogueira antes da noite. {colocar} coloca, {girar_peca} gira",
		"Faça uma fogueira antes da noite. {colocar} coloca, {girar_peca} gira", "Faça uma fogueira antes da noite. A seta gira",
		"Faça uma fogueira antes da noite. Toque no chão"],
	["visao", "{camera} troca a visão: 1ª ou 3ª pessoa",
		"Aperte {o camera} pra trocar a visão",
		"O botão da câmera troca a visão"],
	["jornada", "{jornada} mostra a jornada: o que fazer, e como",
		"{jornada} mostra a jornada: o que fazer, e como", "Toque no quadro do alto pra ver os passos"],
]
# igual às de cima, mas só aparece com um bicho vindo pra cima
const ROLAR := ["rolar", "{rolar} rola pro lado. No começo nada te acerta", "{rolar} rola pro lado. No começo nada te acerta",
	"O botão do lado do pular rola. No começo nada te acerta"]
# e esta, só com uma muda na mão, até plantar a primeira
const MUDA := ["muda", "{colocar} na terra planta a muda. Cresce em 3 dias", "{colocar} na terra planta a muda. Cresce em 3 dias",
	"Mire na terra e toque em Plantar. Cresce em 3 dias", "Toque na terra pra plantar. Cresce em 3 dias"]
# e esta, com um monte de bloco na mão, até a primeira fila
const FILA := ["fila", "Segure {o colocar} e mire pro lado: saem em fila", "Segure {o colocar} e mire pro lado: saem em fila",
	"Segure Colocar e arraste: os blocos saem em fila", "Toque duas vezes e arraste: os blocos saem em fila"]
const MONTE := 8
# e esta, com o arco na mão e flecha na mochila, até acertar a primeira
const ARCO := ["arco", "Segure {o quebrar} pra puxar e solte. De longe, mire acima", "Segure {o quebrar} pra puxar o arco, e solte",
	"Segure Puxar, arraste pra mirar, e solte", "Segure o dedo em cima do bicho, e solte"]
# com um acessório guardado, até vestir o primeiro
const ACESSORIO := ["", "Vista o acessório: {inventario} abre a mochila", "Vista o acessório: {inventario} abre a mochila",
	"Vista o acessório: abra a mochila"]
# as do escudo: a primeira com ele na mochila; as outras com ele no braço e um bicho brigando
const NO_BRACO := ["", "Ponha o escudo na 2ª mão: {inventario} abre a mochila", "Ponha o escudo na 2ª mão: {inventario} abre a mochila",
	"Ponha o escudo na 2ª mão: abra a mochila"]
const DEFENDER := ["", "Segure {o defender} pra defender o que vem de frente", "Segure {o defender} pra defender o que vem de frente",
	"Segure o botão do escudo pra defender, e arraste pra virar"]
const APARAR := ["", "Levante o escudo na hora do golpe: não cansa e atordoa"]
const APAROU_BASTA := 25.0  # s que a dica de aparar ainda insiste
const PERIGO := 9.0
const ENCARADO := "Ele te viu. Recue andando: correr ou chegar perto é briga"
const NA_LUZ := "Sua luz chama o morcego. Apague, e ele desiste"   # com ele, recuar não resolve
const REPAROU := 24.0  # m
const NOITE := "Os lobos têm medo de fogo. Fique perto de uma fogueira"
const CAVERNA := "Minério é em caverna. Ache um arco de pedra e leve tocha"
const FORNALHA := "Na fornalha: minério em Fundir, lenha ou carvão no Fogo"
const FUMACA := "Tem fumaça na serra, pro %s. Algo enorme mora lá"
const POCAS := "Poças de gosma roxa pro %s: slime, e dos grandes"
const MINA := "Tem uma torre de madeira pro %s, com mina embaixo"
const ARVORE := "Árvore enorme e oca pro %s. Dá pra descer nela"
const RAVINA := "Chão rasgado pro %s. É fundo: leve escada de corda"
const RAVINA_A := 95.0  # m
const ESCADA := ["escada", "Mire na beirada e ponha com {o colocar}: a escada desce", "Mire na beirada e ponha com {o colocar}: a escada desce",
	"Mire na beirada e toque em Colocar: a escada desce", "Toque no chão da beirada: a escada desce"]
const NA_ESCADA := "Ande pra parede pra subir, e pra trás pra descer"
const MAR := "Tem terra do outro lado do mar. Dá pra fazer um barco"
const PESCAR := "3 gravetos e 3 cipós viram uma vara de pesca"
# com a vara na mão, até o primeiro peixe: jogar, esperar, puxar
const VARA := [["", "Mire na água e aperte {quebrar} pra jogar a linha", "Mire na água e aperte {quebrar} pra jogar a linha", "Mire na água e toque em Jogar", "Toque na água pra jogar a linha"],
	["", "Espere a boia afundar de vez. Beliscada ainda não vale"],
	["", "Agora! Aperte {quebrar} pra puxar", "Agora! Aperte {quebrar} pra puxar", "Agora! Toque em Puxar!", "Agora! Toque na tela pra puxar"]]
# com o bumerangue na mão, até trazer a primeira coisa
const VAI_E_VOLTA := ["", "Aperte {quebrar}: ele vai e volta, trazendo o que pegar", "Aperte {quebrar}: ele vai e volta, trazendo o que pegar",
	"Mire e toque em Jogar: ele volta trazendo o que pegar", "Toque onde quer acertar: ele volta trazendo o que pegar"]
# com um troféu na mão, até pendurar o primeiro
const TROFEU := ["", "Mire numa parede e aperte {colocar} pra pendurar", "Mire numa parede e aperte {colocar} pra pendurar", "Mire numa parede e toque em Colocar", "Toque numa parede pra pendurar"]
# com a primeira máquina que age na célula da frente na mão
const DE_FRENTE: Array[StringName] = [&"quebrador", &"colocador", &"funil"]
const MAQUINA := ["", "Age no bloco da frente. {girar_peca} gira, {colocar} coloca", "Age no bloco da frente. {girar_peca} gira, {colocar} coloca",
	"Age no bloco da frente. A seta gira, Colocar põe", "Age no bloco da frente. A seta gira, um toque põe"]
# com uma pá de moinho na mão, até prender a primeira
const PRENDER := ["", "Mire no eixo do moinho e aperte {colocar} pra prender a pá", "Mire no eixo do moinho e aperte {colocar} pra prender a pá",
	"Mire no eixo do moinho, lá no alto, e toque em Prender", "Toque no eixo do moinho pra prender a pá"]
# com a primeira composteira na mão
const COMPOSTEIRA := "Muda, cipó e semente que sobram viram adubo nela"
# e com o primeiro triturador
const TRITURADOR := "Vai entre o minério e a fornalha. Com força sobrando, dobra"
# e com um portal, até atravessar pela primeira vez
const PORTAL := "São precisos dois portais, e um deles com energia"
const COZINHAR := "Aqui dá pra cozinhar: %s. O prato faz um bem"
const CAMA := "Com 3 peles dá pra fazer uma cama. Dormir pula a noite"
const PRAIA := 102.0  # m do meio da ilha de casa
const DENTRO := 3.0  # metros de rocha em cima: já entrou

var jogador: Jogador
var quadro: Control  # o PainelObjetivo: aberto, no celular, ele desce até a altura da dica
var _texto := Jornada.texto("", 21 if Toque.usando else 17, Color.WHITE)
var _olhar_em := 0.0
var _comeco := Vector3.INF
var lutando := false       # com um grandão: só a dica de rolar
var _me_encaram := ""         # a dica de agora, de quem está encarando; "" = ninguém
var _aparar_por := APAROU_BASTA
var _fumaca_por := 25.0  # s que ainda fala da fumaça
var _mina_por := 25.0
var _pocas_por := 20.0   # e das poças do slime rei
var _arvore_por := 25.0
var _ravina_por := 20.0
var _subiu_por := 0.0
var _mar_por := 20.0     # e do outro lado do mar
var _pescar_por := 20.0  # e da vara
var _cozinhar_por := 20.0  # e do prato
var _puxava := false     # a boia já estava no fundo: esta dica não espera a vez
var _cama_por := 20.0    # e da cama
var _agora := ""          # a dica de agora, sem as quebras de linha
var _idade := 0.0         # s que ela já ficou na tela
var _relogio := 0.0
var _volta_em := {}       # dica que já foi -> a partir de quando pode voltar
var _urgente := false     # a boia afundou: esta não espera nem some
var _cabia := 0.0         # a largura pra que as linhas foram quebradas

func _init(dono: Jogador) -> void:
	jogador = dono
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = NO_ALTO
	offset_bottom = NO_ALTO
	add_theme_stylebox_override("panel", Jornada.caixa(false))
	_texto.autowrap_mode = TextServer.AUTOWRAP_OFF  # quem quebra é o _em_linhas: texto que quebra sozinho pede altura de sobra
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_texto)
	visible = false

func _process(dt: float) -> void:
	if Jogo.pausado or Jogo.progressao == null:
		visible = false
		return
	_relogio += dt
	_olhar_em -= dt
	var puxe := jogador.pesca.fisgou()
	if _olhar_em <= 0 or puxe != _puxava:
		_olhar_em = OLHA_A_CADA
		_puxava = puxe
		_mostrar(_qual(), puxe)
	_envelhecer(dt)
	if visible and absf(_cabe() - _cabia) > 4.0:  # o quadro do objetivo mudou de tamanho: quebra de novo
		_escrever()
	if visible and quadro != null:
		var dele := quadro.get_global_rect()
		var passa := get_viewport_rect().size.x / 2.0 + size.x / 2.0 - (dele.position.x - 10.0) if quadro.visible and dele.end.y > offset_top else 0.0
		offset_left = -maxf(0.0, passa)  # chega pro lado, em vez de ficar por cima
		offset_right = offset_left

# Na tela ela tem prazo: passado o tempo de ler, some e só volta daqui a um tempo.
func _envelhecer(dt: float) -> void:
	if not visible or _urgente:
		return
	_idade += dt
	if _idade >= _dura(_agora):
		_volta_em[_agora] = _relogio + VOLTA_S
		visible = false

static func _dura(dica: String) -> float:
	return clampf(dica.length() * 0.11, DURA_MIN, DURA_MAX)

func _mostrar(dica: String, urgente := false) -> void:
	_urgente = urgente
	var pode: bool = dica != "" and Opcoes.pegar("dicas") and (urgente or _relogio >= _volta_em.get(dica, 0.0))
	if pode and (dica != _agora or _idade >= _dura(dica)):  # nova, ou de volta depois do descanso
		_agora = dica
		_idade = 0.0
		_escrever()
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.1 if urgente else 0.35)
	visible = pode

func _escrever() -> void:
	_cabia = _cabe()
	_texto.text = _em_linhas(_agora)
	offset_left = 0.0  # largura zero no centro: cresce igual pros dois lados até caber o texto
	offset_right = 0.0
	offset_bottom = offset_top

# A largura que sobra entre as barras da esquerda e o quadro do objetivo.
func _cabe() -> float:
	var tela := get_viewport_rect().size.x
	var direita := tela - BORDA
	if quadro != null and quadro.visible:
		direita = quadro.get_global_rect().position.x - 10.0
	return clampf(direita - BORDA - 30.0, 220.0, LARGURA_NO_DEDO if Toque.usando else LARGURA)

func _em_linhas(dica: String) -> String:
	var fonte := _texto.get_theme_font("font")
	var corpo := _texto.get_theme_font_size("font_size")
	var linhas: Array[String] = []
	for paragrafo: String in dica.split("\n"):
		var linha := ""
		for palavra: String in paragrafo.split(" "):
			var tenta := palavra if linha == "" else linha + " " + palavra
			if linha != "" and fonte.get_string_size(tenta, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x > _cabia:
				linhas.append(linha)
				linha = palavra
			else:
				linha = tenta
		linhas.append(linha)
	return "\n".join(linhas)

func _qual() -> String:
	if _comeco == Vector3.INF:
		_comeco = jogador.corpo.position
	var encarado := _encarado()
	if encarado != "":
		return encarado
	var escudo := _do_escudo()
	var rola := _nas_palavras_de(ROLAR) if _bicho_vindo() else ""
	if escudo != "" and rola != "" and not Toque.usando:
		return rola + "\n" + escudo
	if escudo + rola != "":
		return escudo if escudo != "" else rola
	if lutando:
		return ""
	if _de_noite_no_escuro():
		return NOITE
	if _falta_vestir_acessorio():
		return _nas_palavras_de(ACESSORIO)
	if _falta_a_cama():
		return CAMA
	if _falta_achar_caverna():
		return CAVERNA
	if _falta_fundir():
		return FORNALHA
	if _falta_ver_o_ogro():
		return FUMACA % Jogo.covil.pra_que_lado(jogador.corpo.position)
	if _falta_ver_o_slime_rei():
		return POCAS % Jogo.redutos.pra_que_lado("slime_rei", jogador.corpo.position)
	if _falta_achar_a_mina():
		return MINA % Berco.pra_que_lado("mina")
	if _falta_achar_a_arvore():
		return ARVORE % Berco.pra_que_lado("arvore_oca")
	if Pesca.e_vara(jogador.mao()) and not Jogo.progressao.feito("pescou"):
		var pesca := jogador.pesca
		if pesca.fisgou() or not pesca.ativo():
			return _nas_palavras_de(VARA[2 if pesca.fisgou() else 0])
		return VARA[1][1] if pesca.fase != Pesca.Fase.VOLTA else ""
	if _falta_achar_a_ravina():
		return RAVINA % Ilhas.pra_que_lado(jogador.corpo.position, _meio_da_ravina())
	if jogador.corpo.escada != null and not Jogo.progressao.feito("dica:na_escada"):
		if jogador.corpo.velocidade_y != 0.0 and jogador._dir != Vector3.ZERO:
			_subiu_por += OLHA_A_CADA
		if _subiu_por > 2.5:
			Jogo.progressao.marcar("dica:na_escada")
		return NA_ESCADA
	if jogador.mao() == Construcao.ESCADA and not Jogo.progressao.feito("construiu:escada_corda"):
		return _nas_palavras_de(ESCADA)
	for p: Array in PASSOS:
		if Jogo.progressao.feito("dica:" + p[0]):
			continue
		if not _cumpriu(p[0]):
			return _nas_palavras_de(p)
		Jogo.progressao.marcar("dica:" + p[0])
	if Bumerangue.e_ele(jogador.mao()) and not Jogo.progressao.feito("trouxe"):
		return _nas_palavras_de(VAI_E_VOLTA)
	if jogador.mao() == Moinho.PA and not Jogo.progressao.feito("prendeu_pa"):
		return _nas_palavras_de(PRENDER)
	if Trofeus.tem(jogador.mao()) and not Jogo.progressao.feito("pendurou"):
		return _nas_palavras_de(TROFEU)
	if jogador.mao() in DE_FRENTE and not DE_FRENTE.any(func(id: StringName) -> bool: return Jogo.progressao.feito("construiu:" + id)):
		return _nas_palavras_de(MAQUINA)
	if jogador.mao() == &"composteira" and not Jogo.progressao.feito("construiu:composteira"):
		return COMPOSTEIRA
	if jogador.mao() == &"triturador" and not Jogo.progressao.feito("construiu:triturador"):
		return TRITURADOR
	if jogador.mao() == &"portal" and not Jogo.progressao.feito("usou:portal"):
		return PORTAL
	if _falta_cozinhar():
		return COZINHAR % Dados.nome(StringName(_da_pra_cozinhar()))
	if _falta_pescar():
		return PESCAR
	if _falta_ir_pro_mar():
		return MAR
	if Formas.parte(Acoes.SOLTOS.get(jogador.mao(), 0)) in ["parede", "telha"] and not Jogo.progressao.feito("dica:fila") and jogador.inventario.contar(jogador.mao()) >= MONTE:
		return _nas_palavras_de(FILA)
	if Arco.e_arco(jogador.mao()) and jogador.arco.proxima() != &"" and not Jogo.progressao.feito("dica:arco"):
		return _nas_palavras_de(ARCO)
	return _nas_palavras_de(MUDA) if Pomar.MUDAS.has(jogador.mao()) and not _ja_plantou() else ""

func _falta_vestir_acessorio() -> bool:
	if Jogo.progressao.feito("vestiu:acessorio"):
		return false
	return jogador.inventario.slots.slice(0, Inventario.TAMANHO).any(func(s: Variant) -> bool: return s != null and Dados.item(s["id"]).has("acessorio"))

# De noite, com pele que chega, até fazer a primeira. Só aparece um tempo por partida aberta.
func _falta_a_cama() -> bool:
	if _cama_por <= 0.0 or not Relogio.e_noite() or Jogo.progressao.feito("fabricou:cama") or jogador.inventario.contar(&"pele") < 3:
		return false
	_cama_por -= OLHA_A_CADA
	return true

# Na beira do mar, até fazer o primeiro barco. Só aparece um tempo por partida aberta.
func _falta_ir_pro_mar() -> bool:
	if _mar_por <= 0.0 or Jogo.progressao.feito("fabricou:barco") or not _na_praia():
		return false
	_mar_por -= OLHA_A_CADA
	return true

func _falta_pescar() -> bool:
	if _pescar_por <= 0.0 or Jogo.progressao.feito("fabricou:vara_pesca") or not _na_praia():
		return false
	_pescar_por -= OLHA_A_CADA
	return true

# Perto do fogo, com tudo de um prato na mochila, até cozinhar o primeiro.
func _falta_cozinhar() -> bool:
	if _cozinhar_por <= 0.0 or Pratos.PRATOS.keys().any(CadernoDePratos.cozinhou) or _da_pra_cozinhar() == "" \
			or not Jogo.construcao.estacoes_perto(jogador.corpo.position).has(&"fire"):
		return false
	_cozinhar_por -= OLHA_A_CADA
	return true

func _da_pra_cozinhar() -> String:
	for r: Dictionary in Dados.receitas():
		if Pratos.PRATOS.has(r["saida"]) and r["custo"].keys().all(func(id: String) -> bool: return jogador.inventario.contar(StringName(id)) >= r["custo"][id]):
			return r["saida"]
	return ""

func _na_praia() -> bool:
	var p := jogador.corpo.position
	return jogador.barco == null and Mundo.em_casa(floori(p.x), floori(p.z)) and Vector2(p.x - Mundo.MEIO, p.z - Mundo.MEIO).length() >= PRAIA \
		and Jogo.mundo.fundo(p + Vector3.UP) < DENTRO

func _ja_plantou() -> bool:
	if not Jogo.progressao.feito("dica:muda") and Jogo.pomar != null and not Jogo.pomar.vazio():
		Jogo.progressao.marcar("dica:muda")
	return Jogo.progressao.feito("dica:muda")

func _nas_palavras_de(p: Array) -> String:
	return p.back() if Toque.direto() else p[3] if Toque.usando else Teclas.dizer(p[2] if Controle.usando else p[1])

# Rolar e defender se aprendem de novo em cada jeito de jogar: o comando é outro.
func _aqui(dica: String) -> String:
	return "dica:" + dica + ("" if Toque.usando else "_controle" if Controle.usando else "_tecla")

# Até escapar de um bicho sem briga.
func _encarado() -> String:
	if Jogo.fauna == null or Jogo.progressao.feito("dica:encarado") and Jogo.progressao.feito("dica:na_luz"):
		return ""
	var perto := Jogo.fauna.bichos.filter(func(a: Animal) -> bool: return a.atencao != null and a.corpo.position.distance_to(jogador.corpo.position) < REPAROU)
	var brigando := perto.any(func(a: Animal) -> bool: return a.atencao.fase == Atencao.Fase.BRAVO)
	var encaram := perto.filter(func(a: Animal) -> bool: return a.atencao.fase == Atencao.Fase.ENCARA and not (a is Morcego and a.cerca.has_volume()))   # na sala de dungeon a luz não é a de quem joga
	var agora := ""
	if not brigando and not encaram.is_empty():
		agora = "dica:na_luz" if encaram.all(func(a: Animal) -> bool: return a is Morcego) else "dica:encarado"
	if _me_encaram != "" and agora == "" and not brigando:
		Jogo.progressao.marcar(_me_encaram)
	_me_encaram = agora
	return {"dica:na_luz": NA_LUZ, "dica:encarado": ENCARADO}[agora] if agora != "" and not Jogo.progressao.feito(agora) else ""

# Pôr no braço, segurar uma pancada, aparar uma. Uma de cada vez.
func _do_escudo() -> String:
	var pr := Jogo.progressao
	var e := jogador.escudo
	if not e.tem():
		var guardado := [&"escudo_madeira", &"escudo_ferro"].any(func(id: StringName) -> bool: return jogador.inventario.contar(id) > 0)
		return _nas_palavras_de(NO_BRACO) if guardado and not lutando and not pr.feito("dica:no_braco") else ""
	pr.marcar("dica:no_braco")
	if e.numero > 0:
		pr.marcar(_aqui("defender"))
		if e.defesa == Escudo.Defesa.APAROU:
			pr.marcar("dica:aparar")
	if Jogo.fauna == null or not _brigando():
		return ""
	if not pr.feito(_aqui("defender")):
		return _nas_palavras_de(DEFENDER)
	if pr.feito("dica:aparar"):
		return ""
	_aparar_por -= OLHA_A_CADA
	if _aparar_por <= 0:
		pr.marcar("dica:aparar")
	return APARAR[1]

func _brigando() -> bool:
	return Jogo.fauna.bichos.any(func(a: Animal) -> bool:
		return a.estado == Animal.Estado.ATACA and a.corpo.position.distance_to(jogador.corpo.position) < PERIGO)

# Até rolar uma vez.
func _bicho_vindo() -> bool:
	if Jogo.fauna == null or Jogo.progressao.feito(_aqui("rolar")):
		return false
	if jogador.rolamento.numero > 0:
		Jogo.progressao.marcar(_aqui("rolar"))
		return false
	return _brigando()

# Da picareta de pedra até a primeira caverna. Quem já tirou minério sabe onde fica.
func _falta_achar_caverna() -> bool:
	var pr := Jogo.progressao
	if not pr.feito("fabricou:picareta2") or pr.feito("dica:caverna") \
			or ["cobre", "estanho", "ferro"].any(func(m: String) -> bool: return pr.feito("extraiu:" + m)):
		return false
	if Jogo.mundo.fundo(jogador.corpo.position + Vector3.UP) >= DENTRO:
		pr.marcar("dica:caverna")
		return false
	return true

# Com fornalha no chão e minério na mochila, até sair o primeiro lingote.
func _falta_fundir() -> bool:
	var pr := Jogo.progressao
	return pr.feito("construiu:fornalha") and not pr.feito("fabricou:lingote_cobre|fabricou:lingote_estanho|fabricou:lingote_ferro") \
		and [&"cobre", &"estanho", &"ferro"].any(func(m: StringName) -> bool: return jogador.inventario.contar(m) >= 2)

# Com a primeira espada na mão, até chegar perto dele. Só aparece um tempo por partida aberta, pra não ficar na tela pra sempre.
func _falta_ver_o_ogro() -> bool:
	var c := Jogo.covil
	if c == null or Ilhas.mora("ogro", jogador.corpo.position) == 0 or c.visto or not c.em_casa() or c.lugar == Vector3.INF or Jogo.fauna == null or not Acoes.so_luta(jogador.mao()) \
			or Jogo.mundo.fundo(jogador.corpo.position + Vector3.UP) >= DENTRO:
		return false
	_fumaca_por -= OLHA_A_CADA
	return _fumaca_por > 0

# Quem já derrubou um slime grande, na ilha de casa e com arma na mão, até chegar perto do rei. Também só um tempo por partida aberta.
func _falta_ver_o_slime_rei() -> bool:
	if _pocas_por <= 0 or Jogo.redutos == null or not Jogo.progressao.feito("matou:slime") or not (Acoes.so_luta(jogador.mao()) or jogador.mao() == &"lanca"):
		return false
	var u: Redutos.Um = Jogo.redutos.todos["slime_rei"]
	if u.visto or u.lugar == Vector3.INF or not Jogo.redutos.em_casa("slime_rei") or Ilhas.em(jogador.corpo.position).get("id", "") != "casa" or Jogo.mundo.fundo(jogador.corpo.position + Vector3.UP) >= DENTRO:
		return false
	_pocas_por -= OLHA_A_CADA
	return true

# Com arma pra descer, até pisar na primeira sala. Também só um tempo por partida aberta.
func _falta_achar_a_mina() -> bool:
	if _mina_por <= 0 or Berco.pra_que_lado("mina") == "" or not (Acoes.so_luta(jogador.mao()) or jogador.mao() == &"lanca") or Jogo.mundo.fundo(jogador.corpo.position + Vector3.UP) >= DENTRO:
		return false
	if Jogo.masmorras.lista.any(func(m: Masmorra) -> bool: return m.planta.id == "mina" and not m.estado.vistas.is_empty()):
		return false
	_mina_por -= OLHA_A_CADA
	return true

# Na Terra Grande, com arma, até pisar dentro dela.
func _falta_achar_a_arvore() -> bool:
	if _arvore_por <= 0 or Berco.pra_que_lado("arvore_oca") == "" or not (Acoes.so_luta(jogador.mao()) or jogador.mao() == &"lanca" or Arco.e_arco(jogador.mao())) \
			or Jogo.arquipelago == null or not Jogo.arquipelago.prontas.has("grande"):
		return false
	var ilha: Dictionary = Jogo.arquipelago.prontas["grande"].info
	if not Rect2i(ilha["origem"], Vector2i.ONE * int(ilha["lado"])).has_point(Vector2i(int(jogador.corpo.position.x), int(jogador.corpo.position.z))) or Jogo.mundo.fundo(jogador.corpo.position + Vector3.UP) >= DENTRO:
		return false
	if Jogo.masmorras.lista.any(func(m: Masmorra) -> bool: return m.planta.id == "arvore_oca" and not m.estado.vistas.is_empty()):
		return false
	_arvore_por -= OLHA_A_CADA
	return true

func _meio_da_ravina() -> Vector3:
	var r := Jogo.ravinas.mais_perto(jogador.corpo.position)
	return Vector3(r.meio.x, jogador.corpo.position.y, r.meio.y)

# Passando perto dela, até chegar na beira. Também só um tempo por partida aberta.
func _falta_achar_a_ravina() -> bool:
	if _ravina_por <= 0 or Jogo.ravinas == null or Jogo.ravinas.feitas.is_empty() or Jogo.progressao.feito("achou:ravina") or not Jogo.progressao.feito("fabricou:machado1"):
		return false
	if Fauna._distancia(_meio_da_ravina(), jogador.corpo.position) > RAVINA_A or Jogo.mundo.fundo(jogador.corpo.position + Vector3.UP) >= DENTRO or jogador.barco != null:
		return false
	_ravina_por -= OLHA_A_CADA
	return true

func _cumpriu(id: String) -> bool:
	var pr := Jogo.progressao
	var inv := jogador.inventario
	match id:
		"andar":
			return jogador.corpo.position.distance_to(_comeco) > 5.0 or pr.feito("fabricou:machado1")
		"catar":
			return pr.feito("fabricou:machado1") or inv.contar(&"graveto") >= 3 and inv.contar(&"cipo") >= 2 and inv.contar(&"pedra") >= 2
		"fabricar":
			return pr.feito("fabricou:machado1")
		"cortar":
			return pr.feito("extraiu:madeira") or pr.feito("fabricou:fogueira")
		"fogueira":
			return pr.feito("construiu:fogueira")
		"visao":
			return jogador.camera_rig.modo != CameraRig.Modo.PRIMEIRA
	return pr.feito("dica:" + id)  # "jornada": quem marca é a própria aba

# Só na primeira noite; aprendeu quando chegou perto do fogo ou viu amanhecer.
func _de_noite_no_escuro() -> bool:
	if Jogo.progressao.feito("dica:noite"):
		return false
	var perto := Jogo.fauna != null and Jogo.fauna.fogo_perto(jogador.corpo.position, LONGE_DO_FOGO) != null
	if Relogio.e_noite() and not perto:
		return true
	if Relogio.e_noite() or Relogio.dia() > 1:
		Jogo.progressao.marcar("dica:noite")
	return false

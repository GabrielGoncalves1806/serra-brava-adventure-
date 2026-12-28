extends PanelContainer
class_name Dicas
# Primeiros passos: uma dica por vez, que some quando a pessoa faz. Fica anotado na jornada, então não volta.

const OLHA_A_CADA := 0.3
const LONGE_DO_FOGO := 5.0
# id, texto no teclado, no controle, no dedo e, se for outro, no modo touch. {acao} vira a tecla que está valendo (Teclas.dizer).
# A condição de cada uma está em _cumpriu.
const PASSOS := [
	["andar", "{andar} anda, {correr} corre, {pular} pula e o mouse olha",
		"O analógico esquerdo anda e o direito olha. Aperte {o correr} pra correr, e {o pular} pra pular",
		"O direcional anda, e até a borda corre. Arraste no resto da tela pra olhar"],
	["catar", "Cate graveto, cipó e pedrinha do chão com {o interagir}", "Cate graveto, cipó e pedrinha do chão com {o interagir}",
		"Mire num graveto, cipó ou pedrinha do chão e toque em Pegar", "Chegue perto e toque num graveto, cipó ou pedrinha do chão"],
	["fabricar", "{inventario} abre a mochila. Na aba Oficina, fabrique um machado primitivo",
		"{inventario} abre a mochila. Na aba Oficina, fabrique um machado primitivo", "Abra a mochila. Na aba Oficina, fabrique um machado primitivo"],
	["cortar", "Com o machado na mão, segure {o quebrar} numa árvore", "Com o machado na mão, segure {o quebrar} numa árvore",
		"Com o machado na mão, mire numa árvore e segure Cortar", "Com o machado na mão, segure o dedo numa árvore"],
	["fogueira", "Faça uma fogueira antes de anoitecer. {colocar} coloca, {girar_peca} gira",
		"Faça uma fogueira antes de anoitecer. {colocar} coloca, {girar_peca} gira", "Faça uma fogueira antes de anoitecer. Colocar põe, a seta gira",
		"Faça uma fogueira antes de anoitecer. Toque no chão pra colocar, a seta gira"],
	["visao", "{camera} troca a visão: 1ª ou 3ª pessoa",
		"Aperte {o camera} pra trocar a visão: 1ª ou 3ª pessoa",
		"O botão da câmera troca a visão: 1ª ou 3ª pessoa"],
	["jornada", "{jornada} mostra a jornada: os caminhos, e como se faz cada coisa",
		"{jornada} mostra a jornada: os caminhos, e como se faz cada coisa", "Toque no quadro do alto da tela pra ver os passos. Na mochila, a aba Jornada mostra os caminhos"],
]
# igual às de cima, mas só aparece com um bicho vindo pra cima
const ROLAR := ["rolar", "{rolar} rola pro lado em que você anda. No começo nada te acerta", "{rolar} rola pro lado em que você anda. No começo nada te acerta",
	"O botão do lado do pular rola pro lado em que você anda. No começo nada te acerta"]
# e esta, só com uma muda na mão, até plantar a primeira
const MUDA := ["muda", "{colocar} na terra planta a muda. Em 3 dias ela cresce", "{colocar} na terra planta a muda. Em 3 dias ela cresce",
	"Mire na terra e toque em Plantar. Em 3 dias a muda cresce", "Toque na terra pra plantar a muda. Em 3 dias ela cresce"]
# e esta, com um monte de bloco na mão, até a primeira fila
const FILA := ["fila", "Segure {o colocar} e leve a mira pro lado: os blocos saem em fila", "Segure {o colocar} e leve a mira pro lado: os blocos saem em fila",
	"Segure Colocar e arraste: os blocos saem em fila", "Toque pra pôr um bloco. Tocou de novo na hora e arrastou, eles saem em fila"]
const MONTE := 8
# e esta, com o arco na mão e flecha na mochila, até acertar a primeira
const ARCO := ["arco", "Segure {o quebrar} pra puxar o arco, e solte pra atirar. De longe, mire um pouco acima", "Segure {o quebrar} pra puxar o arco, e solte pra atirar",
	"Segure Puxar, arraste pra mirar, e solte pra atirar", "Segure o dedo em cima do bicho pra puxar o arco, e solte pra atirar"]
# com um acessório guardado, até vestir o primeiro
const ACESSORIO := ["", "Vista o acessório: {inventario} abre a mochila, e os três lugares ficam do lado do boneco", "Vista o acessório: {inventario} abre a mochila, e os três lugares ficam do lado do boneco",
	"Vista o acessório: abra a mochila, e os três lugares ficam do lado do boneco"]
# as do escudo: a primeira com ele na mochila; as outras com ele no braço e um bicho brigando
const NO_BRACO := ["", "Ponha o escudo na 2ª mão: {inventario} abre a mochila, e o lugar fica do lado do boneco", "Ponha o escudo na 2ª mão: {inventario} abre a mochila, e o lugar fica do lado do boneco",
	"Ponha o escudo na 2ª mão: abra a mochila, e o lugar fica do lado do boneco"]
const DEFENDER := ["", "Segure {o defender} pra defender. O escudo segura o que vem da frente", "Segure {o defender} pra defender. O escudo segura o que vem da frente",
	"Segure o botão do escudo pra defender, e arraste pra virar. Ele segura o que vem da frente"]
const APARAR := ["", "Levante o escudo só na hora em que ele bate: não cansa, e ele fica tonto"]
const APAROU_BASTA := 25.0  # s que a dica de aparar ainda insiste
const PERIGO := 9.0
const ENCARADO := "Ele te viu. Recue andando e ele te deixa em paz. Chegar perto ou correr é briga"
const NA_LUZ := "É a sua luz que chama o morcego. Apague ou guarde, e ele perde a graça"   # com ele, recuar não resolve
const REPAROU := 24.0  # m
const NOITE := "Os lobos têm medo de fogo. Fique perto de uma fogueira"
const CAVERNA := "Minério só tem em caverna. Procure um arco de pedra e leve uma tocha"
const FORNALHA := "Abra a fornalha: minério em Fundir, madeira ou carvão no Fogo. Ela trabalha sozinha"
const FUMACA := "Tem fumaça subindo na serra, pro %s. Alguma coisa enorme mora lá"
const POCAS := "Tem poças de gosma roxa pro %s. É coisa de slime, e dos grandes"
const MINA := "Tem uma torre de madeira pro %s. Embaixo dela tem uma mina"
const ARVORE := "Tem uma árvore enorme pro %s, oca por dentro. Dá pra descer nela"
const RAVINA := "O chão está rasgado aqui perto, pro %s. É fundo: leve uma escada de corda, ou ache a trilha"
const RAVINA_A := 95.0  # m
const ESCADA := ["escada", "Mire no chão da beirada e ponha com {o colocar}: a escada desenrola até o chão", "Mire no chão da beirada e ponha com {o colocar}: a escada desenrola até o chão",
	"Mire no chão da beirada e toque em Colocar: a escada desenrola até o chão", "Toque no chão da beirada: a escada desenrola até o chão"]
const NA_ESCADA := "Ande pra parede pra subir, e pra trás pra descer. Parado, você fica"
const MAR := "Tem terra do outro lado do mar. Dá pra fazer um barco"
const PESCAR := "Com 3 gravetos e 3 cipós dá pra fazer uma vara de pesca"
# com a vara na mão, até o primeiro peixe: jogar, esperar, puxar
const VARA := [["", "Mire na água e aperte {quebrar} pra jogar a linha", "Mire na água e aperte {quebrar} pra jogar a linha", "Mire na água e toque em Jogar", "Toque na água pra jogar a linha"],
	["", "Espere a boia afundar de vez. Beliscada ainda não vale"],
	["", "Agora! Aperte {quebrar} pra puxar", "Agora! Aperte {quebrar} pra puxar", "Agora! Toque em Puxar!", "Agora! Toque na tela pra puxar"]]
# com o bumerangue na mão, até trazer a primeira coisa
const VAI_E_VOLTA := ["", "Aperte {quebrar} e ele vai, bate e volta. O que estiver no caminho vem junto", "Aperte {quebrar} e ele vai, bate e volta. O que estiver no caminho vem junto",
	"Mire e toque em Jogar: ele vai, bate e volta. O que estiver no caminho vem junto", "Toque onde quer acertar: ele vai, bate e volta. O que estiver no caminho vem junto"]
# com um troféu na mão, até pendurar o primeiro
const TROFEU := ["", "Mire numa parede e aperte {colocar} pra pendurar", "Mire numa parede e aperte {colocar} pra pendurar", "Mire numa parede e toque em Colocar", "Toque numa parede pra pendurar"]
# com a primeira máquina que age na célula da frente na mão
const DE_FRENTE: Array[StringName] = [&"quebrador", &"colocador", &"funil"]
const MAQUINA := ["", "Ela trabalha no bloco da frente. {girar_peca} gira, {colocar} coloca", "Ela trabalha no bloco da frente. {girar_peca} gira, {colocar} coloca",
	"Ela trabalha no bloco da frente. A seta gira, Colocar põe", "Ela trabalha no bloco da frente. A seta gira, e um toque no chão põe"]
# com uma pá de moinho na mão, até prender a primeira
const PRENDER := ["", "Mire no eixo do moinho, lá no alto, e aperte {colocar} pra prender a pá", "Mire no eixo do moinho, lá no alto, e aperte {colocar} pra prender a pá",
	"Mire no eixo do moinho, lá no alto, e toque em Prender", "Toque no eixo do moinho, lá no alto, pra prender a pá"]
# com a primeira composteira na mão
const COMPOSTEIRA := "Muda, cipó e semente que sobram viram composto nela, devagar. Ele aduba a horta e a árvore"
# e com o primeiro triturador
const TRITURADOR := "Ponha ele entre o minério e a fornalha. Quanto mais força sobrar na rede, mais vezes o minério sai em dobro"
# e com um portal, até atravessar pela primeira vez
const PORTAL := "São precisos dois: de um se sai no outro, em qualquer ilha. Basta um deles ter energia"
const COZINHAR := "Com o que você tem dá pra cozinhar um prato aqui: %s. Ele faz um bem por uns minutos"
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

func _init(dono: Jogador) -> void:
	jogador = dono
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = 210 if Toque.usando else 14  # no dedo, embaixo do objetivo aberto
	add_theme_stylebox_override("panel", Jornada.caixa(false))
	_texto.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_texto)
	visible = false

func _process(dt: float) -> void:
	if Jogo.pausado or Jogo.progressao == null:
		visible = false
		return
	_olhar_em -= dt
	var puxe := jogador.pesca.fisgou()
	if _olhar_em <= 0 or puxe != _puxava:
		_olhar_em = OLHA_A_CADA
		_puxava = puxe
		_mostrar(_qual())
	if visible and quadro != null:
		var dele := quadro.get_global_rect()
		var passa := get_viewport_rect().size.x / 2.0 + size.x / 2.0 - (dele.position.x - 10.0) if quadro.visible and dele.end.y > offset_top else 0.0
		offset_left = -maxf(0.0, passa)  # chega pro lado, em vez de ficar por cima
		offset_right = offset_left

func _mostrar(dica: String) -> void:
	visible = dica != ""
	if visible and _texto.text != dica:
		_texto.text = dica
		offset_left = 0.0  # largura zero no centro: cresce igual pros dois lados até caber o texto
		offset_right = 0.0
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.1 if _puxava else 0.35)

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

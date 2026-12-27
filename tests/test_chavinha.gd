extends RefCounted
# A chavinha de ligar e desligar se vê nos dois estados, e um não se confunde com o outro (tarefa Z3).

func _certo(certo: Array) -> bool:
	if certo.has(false):
		print("   ", certo)
	return not certo.has(false)

func _raiz() -> Window:
	return (Engine.get_main_loop() as SceneTree).root

# A cor num ponto do desenho, em fração dele.
func _cor(t: Texture2D, x: float, y: float) -> Color:
	var img := t.get_image()
	return img.get_pixel(int(x * (img.get_width() - 1)), int(y * (img.get_height() - 1)))

# Quanto uma cor se destaca da outra, como o olho vê: 1 = iguais.
func _destaca(a: Color, b: Color) -> float:
	var la := a.srgb_to_linear().get_luminance() + 0.05
	var lb := b.srgb_to_linear().get_luminance() + 0.05
	return maxf(la, lb) / minf(la, lb)

# O ponto mais claro da borda de cima, onde não há pino.
func _borda(t: Texture2D) -> Color:
	var melhor := Color(0, 0, 0)
	var img := t.get_image()
	for y in int(img.get_height() * 0.2):
		var c := img.get_pixel(img.get_width() / 2, y)
		if c.a > 0.9 and c.get_luminance() > melhor.get_luminance():
			melhor = c
	return melhor

func test_os_dois_estados_se_veem() -> bool:
	Estilo.aplicar()
	var c := CheckButton.new()
	_raiz().add_child(c)
	var ligada := c.get_theme_icon("checked")
	var desligada := c.get_theme_icon("unchecked")
	var fundo := Color(Estilo.FUNDO, 1.0)
	# desligada: pino claro à esquerda, trilho escuro com borda que aparece no fundo da tela
	var pino := _cor(desligada, 0.27, 0.5)
	var trilho := _cor(desligada, 0.73, 0.5)
	var certo := [ligada != null and desligada != null, _destaca(pino, trilho) >= 4.5, _destaca(_borda(desligada), fundo) >= 3.0, pino.a > 0.9 and trilho.a > 0.9]
	# ligada: o pino vai pra direita e o trilho acende
	certo.append(_destaca(_cor(ligada, 0.27, 0.5), trilho) >= 4.5)
	certo.append(_destaca(_cor(ligada, 0.73, 0.5), _cor(ligada, 0.27, 0.5)) >= 1.25)  # o pino se vê no trilho aceso
	certo.append(_destaca(_borda(ligada), fundo) >= 3.0)
	certo.append(ligada.get_size() == desligada.get_size() and ligada.get_width() >= 40 and ligada.get_height() >= 22)
	c.free()
	return _certo(certo)

# Apagada (que não dá pra mexer) continua visível, só mais fraca.
func test_a_apagada_tambem_tem_desenho() -> bool:
	Estilo.aplicar()
	var c := CheckButton.new()
	_raiz().add_child(c)
	var certo := []
	for par: Array in [["checked_disabled", "checked"], ["unchecked_disabled", "unchecked"]]:
		var fraca := c.get_theme_icon(par[0])
		var forte := c.get_theme_icon(par[1])
		certo.append(fraca.get_size() == forte.get_size())
		certo.append(_borda_a(fraca) > 0.2 and _borda_a(fraca) < 0.8)
	c.free()
	return _certo(certo)

func _borda_a(t: Texture2D) -> float:
	var img := t.get_image()
	var a := 0.0
	for y in int(img.get_height() * 0.2):
		a = maxf(a, img.get_pixel(img.get_width() / 2, y).a)
	return a

# Toda chavinha do jogo usa o mesmo desenho: a das opções e a do marcador do mapa.
func test_todas_usam_o_mesmo() -> bool:
	Estilo.aplicar()
	var o := TelaOpcoes.new()
	_raiz().add_child(o)
	var marcador := FichaMarcador.new()
	_raiz().add_child(marcador)
	var chaves := o.find_children("*", "CheckButton", true, false)
	chaves.append(marcador.a_vista)
	var modelo: Texture2D = (chaves[0] as CheckButton).get_theme_icon("unchecked")
	var certo := [chaves.size() >= 6, chaves.all(func(c: CheckButton) -> bool: return c.get_theme_icon("unchecked") == modelo)]
	o.free()
	marcador.free()
	return _certo(certo)

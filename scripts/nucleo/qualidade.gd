extends RefCounted
class_name Qualidade
# Quanto desenhar. Alta é o jogo como sempre foi; Leve é pra celular de entrada.
# O nível põe tudo no lugar; resolução, sombra do sol, sombra das tochas e distância ainda se mexem uma a uma (opções, -1 = a do nível).

enum { LEVE, MEDIA, ALTA }
const NOMES: Array[String] = ["Leve", "Média", "Alta"]
const MEXIDAS: Array[String] = ["resolucao", "sombra_do_sol", "sombra_das_tochas", "distancia"]
const DE_LONGE: Array[String] = ["vista", "miudo", "fundo", "relva", "mato"]  # o que a distância leva junto
# escala = resolução do 3D; vista = até onde se enxerga, em metros (INF = manda o clima)
# miudo, fundo = até onde aparece coisa pequena, e o que está dentro da rocha; relva, mato = até onde tem mato, e quanto dele
# sombra = alcance da do sol; tocha = quais das presas também fazem (Fogo.Sombras); canto = sombra de canto (SSAO); brilho = glow
# pintura_leve = os shaders de celular, com o desenho pronto e a luz por vértice, e poucas faces longe
const NIVEIS: Array[Dictionary] = [
	{"escala": 0.6, "vista": 68.0, "miudo": 28.0, "fundo": 30.0, "relva": 24.0, "mato": 0.6, "sombra": 26.0, "tocha": Fogo.Sombras.SEM,
		"divisoes": DirectionalLight3D.SHADOW_ORTHOGONAL, "brilho": false, "canto": false, "pintura_leve": true},
	{"escala": 0.8, "vista": 110.0, "miudo": 50.0, "fundo": 45.0, "relva": 45.0, "mato": 1.0, "sombra": 42.0, "tocha": Fogo.Sombras.PERTO,
		"divisoes": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "brilho": true, "canto": false, "pintura_leve": false},
	{"escala": 1.0, "vista": INF, "miudo": 85.0, "fundo": 0.0, "relva": 80.0, "mato": 1.0, "sombra": 70.0, "tocha": Fogo.Sombras.TODAS,
		"divisoes": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "brilho": true, "canto": true, "pintura_leve": false},
]

static func nivel() -> int:
	var n: int = Opcoes.pegar("qualidade")
	return n if n in [LEVE, MEDIA, ALTA] else (LEVE if OS.has_feature("mobile") else ALTA)

# O que a partida desenha agora: o nível, com o que foi mexido por cima.
static func agora() -> Dictionary:
	var q := NIVEIS[nivel()].duplicate()
	q["escala"] = resolucao()
	q["sombra_so_embaixo"] = not sombra_do_sol()  # nunca zero de todo: caverna rasa só é escura por causa dela
	q["tocha"] = tochas()
	for chave: String in DE_LONGE:
		q[chave] = NIVEIS[distancia()][chave]
	return q

static func resolucao() -> float:
	var v: float = Opcoes.pegar("resolucao")
	return NIVEIS[nivel()]["escala"] if v < 0.0 else clampf(v, 0.5, 1.0)

static func sombra_do_sol() -> bool:
	return Opcoes.pegar("sombra_do_sol") != 0

static func tochas() -> int:
	var v: int = Opcoes.pegar("sombra_das_tochas")
	return NIVEIS[nivel()]["tocha"] if v < 0 else mini(v, Fogo.Sombras.TODAS)

static func distancia() -> int:
	var v: int = Opcoes.pegar("distancia")
	return nivel() if v < 0 else mini(v, ALTA)

static func personalizada() -> bool:
	return MEXIDAS.any(func(chave: String) -> bool: return float(Opcoes.pegar(chave)) >= 0.0)

# Escolher um nível desfaz o que foi mexido.
static func escolher(n: int) -> void:
	Opcoes.mudar("qualidade", n)
	for chave: String in MEXIDAS:
		Opcoes.mudar(chave, Opcoes.PADRAO[chave])

# Uma das quatro, por fora do nível. Igual ao que o nível já pede não conta como mexida.
static func mexer(chave: String, valor: Variant) -> void:
	var do_nivel: Variant = {"resolucao": NIVEIS[nivel()]["escala"], "sombra_do_sol": 1, "sombra_das_tochas": NIVEIS[nivel()]["tocha"], "distancia": nivel()}[chave]
	Opcoes.mudar(chave, Opcoes.PADRAO[chave] if is_equal_approx(float(valor), float(do_nivel)) else valor)

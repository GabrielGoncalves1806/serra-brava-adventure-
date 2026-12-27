extends RefCounted
class_name Qualidade
# Quanto desenhar. Alta é o jogo como sempre foi; Leve é pra celular de entrada.

enum { LEVE, MEDIA, ALTA }
const NOMES: Array[String] = ["Leve", "Média", "Alta"]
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

static func agora() -> Dictionary:
	return NIVEIS[nivel()]

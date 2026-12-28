extends Node3D
class_name Clima
# O ar do lugar onde o jogador está: luz, neblina e o que flutua. Muda devagar de um bioma pro outro. Só desenho e aviso.

const DEMORA_S := 2.2
const NEVE_DE := 39.0      # altura em que começa a nevar
const NEVE_ATE := 43.0
# sol e ambiente multiplicam a luz da hora; névoa em metros; tom = pra onde puxa a cor dela, e quanto
const AR := {
	Terreno.Bioma.CAMPO: {"sol": 1.0, "ambiente": 1.0, "de": 60.0, "ate": 185.0, "tom": Color("#9fc9d8"), "puxa": 0.0},
	Terreno.Bioma.MATA: {"sol": 0.45, "ambiente": 0.62, "de": 10.0, "ate": 90.0, "tom": Color("#5f8a70"), "puxa": 0.75},
	Terreno.Bioma.SERRA: {"sol": 1.0, "ambiente": 1.0, "de": 60.0, "ate": 185.0, "tom": Color("#9fc9d8"), "puxa": 0.0},
	Terreno.Bioma.PANTANO: {"sol": 0.72, "ambiente": 0.85, "de": 6.0, "ate": 80.0, "tom": Color("#a3ab86"), "puxa": 0.8},
	Terreno.Bioma.OUTONO: {"sol": 1.0, "ambiente": 1.0, "de": 34.0, "ate": 175.0, "tom": Color("#f3cf98"), "puxa": 0.42},
	Terreno.Bioma.CANION: {"sol": 1.08, "ambiente": 0.95, "de": 45.0, "ate": 185.0, "tom": Color("#edc39a"), "puxa": 0.5},
}
const NEVANDO := {"sol": 0.85, "ambiente": 1.05, "de": 14.0, "ate": 105.0, "tom": Color("#dfe9f3"), "puxa": 0.85}
const EMBAIXO := {"de": 3.0, "ate": 42.0, "tom": Color("#040509")}
const NO_RASGO := {"de": 26.0, "ate": 150.0, "tom": Color("#4a565a"), "puxa": 0.9}   # no fundo da ravina a pedra está na sombra: neblina clara, ali, é um bloco de vidro no caminho
const PERTO_DELA: Array[Vector2i] = [Vector2i.ZERO, Vector2i(4, 0), Vector2i(-4, 0), Vector2i(0, 4), Vector2i(0, -4), Vector2i(3, 3), Vector2i(-3, 3), Vector2i(3, -3), Vector2i(-3, -3)]
const AVISOS := {
	Terreno.Bioma.MATA: ["mata", "Mata fechada. Aqui tem lobo até de dia"],
	Terreno.Bioma.SERRA: ["serra", "Serra. Lá em cima faz frio"],
	Terreno.Bioma.OUTONO: ["outono", "Bosque de outono. No alto do morro tem um cogumelo do tamanho de uma torre"],
	Terreno.Bioma.CANION: ["canion", "Cânion. Tem uma ponte de corda lá em cima"],
	Terreno.Bioma.PANTANO: ["pantano", "Pântano. Procure a flor que brilha"],
}

var sol := 1.0
var ambiente := 1.0
var nevoa_de := 60.0
var nevoa_ate := 185.0
var tom := Color("#9fc9d8")
var puxa := 0.0
var neve := 0.0            # 0..1
var embaixo := 0.0         # 0..1, da boca até o fundo da caverna
var na_ravina := 0.0       # 0 ou 1, devagar: na beirada dela ou lá dentro. A neblina recua
var no_rasgo := 0.0        # 0..1, da beirada pra baixo. A cor dela escurece
var _chegou := false
var _bioma := -1
var _ha := 0.0             # segundos neste bioma
var _flocos: CPUParticles3D
var _vagalumes: CPUParticles3D
var _poeira: CPUParticles3D
var _areia: CPUParticles3D
var _moitas := Moitas.new()
var _folhas := FolhasCaindo.new()

func _ready() -> void:
	_flocos = _solto(700, 7.0, 0.085, Color(0.93, 0.96, 1.0), Vector3(14, 3, 14), Vector3(0, 8, 0))
	_flocos.gravity = Vector3(-0.35, -1.1, 0.2)
	_flocos.direction = Vector3(-0.4, -1, 0.2)
	_flocos.initial_velocity_min = 0.6
	_flocos.initial_velocity_max = 1.5
	_vagalumes = _solto(80, 5.0, 0.06, Color(2.6, 3.0, 0.8), Vector3(11, 1.3, 11), Vector3(0, 1.5, 0))
	_poeira = _solto(90, 8.0, 0.045, Color(0.95, 1.05, 0.7), Vector3(9, 2.2, 9), Vector3(0, 2.2, 0))
	_areia = _solto(110, 5.0, 0.05, Color(1.0, 0.80, 0.56), Vector3(13, 3.5, 13), Vector3(0, 2.6, 0))
	_moitas.top_level = true
	add_child(_moitas)
	add_child(_folhas)
	for p: CPUParticles3D in [_vagalumes, _poeira, _areia]:  # nascem e somem encolhendo, vagando à toa
		p.gravity = Vector3.ZERO
		p.spread = 180.0
		p.initial_velocity_min = 0.1
		p.initial_velocity_max = 0.5
		p.scale_amount_curve = Curve.new()
		for ponto: Vector2 in [Vector2(0, 0), Vector2(0.25, 1), Vector2(0.5, 0.35), Vector2(0.75, 1), Vector2(1, 0)]:
			p.scale_amount_curve.add_point(ponto)
	_areia.direction = Moitas.VENTO  # esta o vento leva
	_areia.spread = 14.0
	_areia.initial_velocity_min = 1.2
	_areia.initial_velocity_max = 3.4

func _solto(quantos: int, vida: float, tamanho: float, cor: Color, area: Vector3, onde: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = quantos
	p.lifetime = vida
	p.preprocess = vida
	p.position = onde
	p.emitting = false
	p.local_coords = false  # não anda junto com o jogador depois de nascer
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = area
	p.scale_amount_min = 0.5
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gema := PrismMesh.new()
	gema.size = Vector3.ONE * tamanho
	gema.material = StandardMaterial3D.new()
	gema.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gema.material.albedo_color = cor
	p.mesh = gema
	add_child(p)
	Particulas.cuidar(p)
	return p

func _process(dt: float) -> void:
	passar(dt)
	if Jogo.jogador == null:
		return
	position = Jogo.jogador.corpo.position
	var ao_ar_livre := embaixo < 0.3
	_flocos.emitting = neve > 0.25 and ao_ar_livre and not Jogo.mundo.coberto(position + Vector3.UP)
	_vagalumes.emitting = ao_ar_livre and _bioma in [Terreno.Bioma.PANTANO, Terreno.Bioma.OUTONO] and Relogio.fracao() > 0.56
	_poeira.emitting = ao_ar_livre and _bioma == Terreno.Bioma.MATA and not Relogio.e_noite()
	_areia.emitting = ao_ar_livre and _bioma == Terreno.Bioma.CANION
	_moitas.passar(dt, _areia.emitting)
	_folhas.passar(dt, ao_ar_livre and _bioma == Terreno.Bioma.OUTONO)

# Pulou longe: o ar já é o de lá, sem passar devagar de um pro outro.
func chegar() -> void:
	_chegou = false
	passar(0.0)

func passar(dt: float) -> void:
	var j := Jogo.jogador
	if j == null or j.corpo == null:
		return
	var onde := j.corpo.position
	var aqui := Ilhas.ar(onde)
	var alvo: Dictionary = AR.get(aqui, AR[Terreno.Bioma.CAMPO])
	var frio := smoothstep(NEVE_DE, NEVE_ATE, onde.y) if aqui == Terreno.Bioma.SERRA else 0.0
	var k := 1.0 - exp(-dt / DEMORA_S * 1.6) if _chegou else 1.0  # abriu a partida: já nasce certo
	_chegou = true
	neve = lerpf(neve, frio, k)
	embaixo = lerpf(embaixo, smoothstep(1.5, 7.0, Jogo.mundo.fundo(onde + Vector3.UP)), k)
	var c := Vector2i(floori(onde.x), floori(onde.z))
	na_ravina = lerpf(na_ravina, float(PERTO_DELA.any(func(d: Vector2i) -> bool: return Jogo.mundo.no_rasgo(c.x + d.x, c.y + d.y))), k)
	no_rasgo = lerpf(no_rasgo, smoothstep(0.0, 7.0, Jogo.mundo.nasceu(c.x, c.y) - onde.y) if Jogo.mundo.no_rasgo(c.x, c.y) else 0.0, k)
	# embaixo da terra o sol e o ambiente ficam: quem apaga é a rocha, ponto a ponto, no shader
	sol = lerpf(sol, lerpf(alvo["sol"], NEVANDO["sol"], frio), k)
	ambiente = lerpf(ambiente, lerpf(alvo["ambiente"], NEVANDO["ambiente"], frio), k)
	nevoa_de = lerpf(nevoa_de, lerpf(lerpf(lerpf(alvo["de"], NEVANDO["de"], frio), NO_RASGO["de"], na_ravina), EMBAIXO["de"], embaixo), k)
	nevoa_ate = lerpf(nevoa_ate, lerpf(lerpf(lerpf(alvo["ate"], NEVANDO["ate"], frio), NO_RASGO["ate"], na_ravina), EMBAIXO["ate"], embaixo), k)
	tom = tom.lerp((alvo["tom"] as Color).lerp(NEVANDO["tom"], frio), k)
	puxa = lerpf(puxa, lerpf(alvo["puxa"], NEVANDO["puxa"], frio), k)
	_ha = _ha + dt if aqui == _bioma else 0.0
	_bioma = aqui
	if _ha > 1.5 and embaixo < 0.5 and AVISOS.has(aqui) and Jogo.progressao != null and not Jogo.progressao.feito("viu:" + AVISOS[aqui][0]) \
			and (aqui != Terreno.Bioma.MATA or Ilhas.mora("lobo", Jogo.jogador.corpo.position) > 0):
		Jogo.progressao.marcar("viu:" + AVISOS[aqui][0])
		Eventos.aviso.emit(AVISOS[aqui][1])

# A neblina da hora, puxada pro tom do lugar. De noite o tom escurece junto. no_ceu = pro alto do céu, que de dentro da ravina é o mesmo de fora.
func neblina(da_hora: Color, claro: float, no_ceu := false) -> Color:
	var noite := lerpf(0.13, 1.0, claro)
	return da_hora.lerp(tom * noite, puxa).lerp(NO_RASGO["tom"] * noite, 0.0 if no_ceu else NO_RASGO["puxa"] * no_rasgo).lerp(EMBAIXO["tom"], embaixo)

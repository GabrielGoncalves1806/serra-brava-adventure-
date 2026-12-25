extends RefCounted
class_name PoseDeLuta
# Os quadros de cada golpe e a passagem entre eles. A 3ª pessoa (CORPO) e a 1ª (PERTO) têm cada uma a sua tabela.
# Quadro: [quando (0 a 1), como vai até o próximo, pra onde a lâmina aponta, pra onde o fio corta, os lugares].

const CHEGA_S := 0.07   # do descanso até o golpe
const SOLTA_S := 0.24   # e de volta
const EMENDA := 0.16    # em que pedaço do golpe ele deixa o fim do anterior

const J := Golpe.Jeito
# Lugares: giro do tronco, quadril, mão direita, mão esquerda, pé direito, pé esquerdo. Frente +Z, direita -X, chão 0.
const CORPO := {
	J.DIREITA: [
		[0.00, "chega", Vector3(-.5, .7, .3), Vector3(-.3, -.2, 1), [Vector3(.05, -.35, 0), Vector3(0, -.03, 0), Vector3(-.5, 1.1, .2), Vector3(.3, 1.1, .3), Vector3(-.13, 0, -.12), Vector3(.13, 0, .14)]],
		[0.20, "sai", Vector3(-.65, .4, -.65), Vector3(-.7, 0, .7), [Vector3(-.05, -.95, .06), Vector3(-.03, -.07, -.07), Vector3(-.6, 1.32, -.16), Vector3(.12, 1.12, .42), Vector3(-.15, 0, -.24), Vector3(.13, 0, .2)]],
		[0.36, "reto", Vector3(-.15, .02, 1), Vector3(1, -.12, .1), [Vector3(.2, .12, -.04), Vector3(.02, -.13, .12), Vector3(-.12, 1.14, .6), Vector3(.4, 1.02, .02), Vector3(-.13, 0, .36), Vector3(.14, 0, -.2)]],
		[0.48, "chega", Vector3(.95, -.18, .2), Vector3(.2, -.1, -1), [Vector3(.24, .8, -.1), Vector3(.04, -.15, .16), Vector3(.38, .98, .42), Vector3(.46, 1.0, -.22), Vector3(-.13, 0, .38), Vector3(.14, 0, -.24)]],
		[1.00, "reto", Vector3(.85, .1, -.5), Vector3(-.4, 0, -.9), [Vector3(.12, .62, -.04), Vector3(.02, -.1, .1), Vector3(.4, 1.0, .3), Vector3(.45, 1.02, -.1), Vector3(-.13, 0, .3), Vector3(.13, 0, -.2)]]],
	J.ESQUERDA: [
		[0.00, "chega", Vector3(.85, .1, -.5), Vector3(-.4, 0, -.9), [Vector3(.12, .62, -.04), Vector3(.02, -.1, .1), Vector3(.4, 1.0, .3), Vector3(.45, 1.02, -.1), Vector3(-.13, 0, .3), Vector3(.13, 0, -.2)]],
		[0.20, "sai", Vector3(.7, .5, -.55), Vector3(.6, 0, .8), [Vector3(-.02, .95, -.06), Vector3(.03, -.06, -.04), Vector3(.34, 1.28, .22), Vector3(.5, 1.05, -.1), Vector3(-.13, 0, .16), Vector3(.14, 0, -.22)]],
		[0.36, "reto", Vector3(.1, .02, 1), Vector3(-1, -.12, .1), [Vector3(.2, .05, .04), Vector3(-.02, -.13, .12), Vector3(-.1, 1.16, .6), Vector3(.42, 1.0, .12), Vector3(-.14, 0, -.2), Vector3(.13, 0, .36)]],
		[0.48, "chega", Vector3(-.95, -.12, .2), Vector3(-.2, -.1, -1), [Vector3(.2, -.7, .1), Vector3(-.04, -.15, .16), Vector3(-.62, 1.06, .3), Vector3(.36, 1.0, .34), Vector3(-.14, 0, -.24), Vector3(.13, 0, .38)]],
		[1.00, "reto", Vector3(-.85, .25, -.35), Vector3(.35, 0, -.9), [Vector3(.1, -.5, .04), Vector3(-.02, -.09, .08), Vector3(-.6, 1.06, .16), Vector3(.32, 1.05, .32), Vector3(-.14, 0, -.16), Vector3(.13, 0, .28)]]],
	J.CIMA: [
		[0.00, "chega", Vector3(-.6, .6, .1), Vector3(.2, .2, 1), [Vector3(.05, -.4, 0), Vector3(0, -.05, 0), Vector3(-.5, 1.2, .15), Vector3(.2, 1.2, .3), Vector3(-.14, 0, -.12), Vector3(.13, 0, .2)]],
		[0.24, "sai", Vector3(.05, .1, -1), Vector3(0, 1, .1), [Vector3(-.3, -.25, .02), Vector3(0, .02, -.1), Vector3(-.16, 1.86, -.02), Vector3(-.02, 1.8, .04), Vector3(-.15, 0, -.22), Vector3(.13, .03, .14)]],
		[0.36, "reto", Vector3(0, .25, 1), Vector3(0, -1, .25), [Vector3(.35, 0, 0), Vector3(0, -.16, .16), Vector3(-.1, 1.22, .66), Vector3(.02, 1.14, .58), Vector3(-.14, 0, .4), Vector3(.14, 0, -.28)]],
		[0.45, "chega", Vector3(.05, -.62, .8), Vector3(0, -.8, -.6), [Vector3(.62, .08, 0), Vector3(0, -.27, .22), Vector3(-.06, .74, .66), Vector3(.05, .72, .56), Vector3(-.14, 0, .46), Vector3(.14, 0, -.36)]],
		[0.74, "liso", Vector3(.05, -.55, .85), Vector3(0, -.85, -.55), [Vector3(.56, .06, 0), Vector3(0, -.25, .2), Vector3(-.07, .78, .64), Vector3(.05, .75, .55), Vector3(-.14, 0, .46), Vector3(.14, 0, -.36)]],
		[1.00, "reto", Vector3(-.2, .2, .95), Vector3(0, -1, .2), [Vector3(.2, -.1, 0), Vector3(0, -.1, .1), Vector3(-.3, .95, .42), Vector3(.25, 1.0, .35), Vector3(-.14, 0, .26), Vector3(.13, 0, -.16)]]],
	J.ESTOCADA: [
		[0.00, "chega", Vector3(.1, .1, 1), Vector3(0, -1, .1), [Vector3(.05, -.35, 0), Vector3(0, -.04, 0), Vector3(-.4, 1.05, .1), Vector3(.02, 1.1, .5), Vector3(-.13, 0, -.14), Vector3(.13, 0, .16)]],
		[0.24, "sai", Vector3(.12, .05, 1), Vector3(0, -1, .05), [Vector3(-.02, -.85, .05), Vector3(-.02, -.12, -.16), Vector3(-.48, 1.12, -.26), Vector3(-.12, 1.14, .4), Vector3(-.15, 0, -.34), Vector3(.13, 0, .18)]],
		[0.36, "chega", Vector3(.02, -.03, 1), Vector3(0, -1, -.03), [Vector3(.3, .45, 0), Vector3(0, -.2, .24), Vector3(-.12, 1.18, .74), Vector3(.42, 1.02, .16), Vector3(-.13, 0, .5), Vector3(.14, 0, -.34)]],
		[0.52, "liso", Vector3(.02, -.03, 1), Vector3(0, -1, -.03), [Vector3(.3, .45, 0), Vector3(0, -.2, .24), Vector3(-.12, 1.17, .72), Vector3(.42, 1.02, .16), Vector3(-.13, 0, .5), Vector3(.14, 0, -.34)]],
		[1.00, "reto", Vector3(.1, .1, 1), Vector3(0, -1, .1), [Vector3(.08, -.3, 0), Vector3(0, -.05, .02), Vector3(-.4, 1.05, .14), Vector3(.02, 1.1, .5), Vector3(-.13, 0, .1), Vector3(.13, 0, 0)]]],
	J.PANCADA: [
		[0.00, "chega", Vector3(-.4, .8, .2), Vector3(.2, 0, 1), [Vector3(.05, -.35, 0), Vector3(0, -.03, 0), Vector3(-.48, 1.15, .2), Vector3(.3, 1.1, .3), Vector3(-.13, 0, -.12), Vector3(.13, 0, .14)]],
		[0.22, "sai", Vector3(-.35, .55, -.75), Vector3(-.1, .8, .6), [Vector3(-.18, -.7, .06), Vector3(-.02, 0, -.09), Vector3(-.42, 1.68, -.06), Vector3(.1, 1.3, .4), Vector3(-.15, 0, -.22), Vector3(.13, 0, .18)]],
		[0.36, "reto", Vector3(-.1, .4, .9), Vector3(.4, -.9, .3), [Vector3(.3, .1, 0), Vector3(0, -.13, .13), Vector3(-.12, 1.2, .62), Vector3(.4, 1.0, .1), Vector3(-.13, 0, .36), Vector3(.14, 0, -.22)]],
		[0.48, "chega", Vector3(.45, -.5, .75), Vector3(.2, -.8, -.6), [Vector3(.48, .55, -.05), Vector3(.02, -.19, .18), Vector3(.2, .8, .56), Vector3(.45, .95, -.12), Vector3(-.13, 0, .38), Vector3(.14, 0, -.28)]],
		[1.00, "reto", Vector3(.2, .1, 1), Vector3(.1, -1, .1), [Vector3(.15, .15, 0), Vector3(0, -.07, .06), Vector3(-.15, 1.0, .45), Vector3(.35, 1.05, .15), Vector3(-.13, 0, .2), Vector3(.13, 0, -.12)]]],
	J.SOCO: [
		[0.00, "chega", Vector3(0, .3, 1), Vector3(0, -1, .3), [Vector3(.08, -.25, 0), Vector3(0, -.04, 0), Vector3(-.28, 1.22, .22), Vector3(.18, 1.25, .34), Vector3(-.13, 0, -.12), Vector3(.13, 0, .14)]],
		[0.20, "sai", Vector3(0, .1, 1), Vector3(0, -1, .1), [Vector3(-.02, -.8, .04), Vector3(-.02, -.08, -.08), Vector3(-.42, 1.2, -.12), Vector3(.1, 1.28, .4), Vector3(-.15, 0, -.22), Vector3(.13, 0, .2)]],
		[0.36, "chega", Vector3(0, 0, 1), Vector3(0, -1, 0), [Vector3(.25, .6, 0), Vector3(.02, -.13, .16), Vector3(0, 1.26, .72), Vector3(.36, 1.2, .1), Vector3(-.13, 0, .32), Vector3(.14, 0, -.22)]],
		[0.50, "liso", Vector3(0, 0, 1), Vector3(0, -1, 0), [Vector3(.22, .5, 0), Vector3(.02, -.12, .14), Vector3(-.02, 1.25, .66), Vector3(.35, 1.2, .12), Vector3(-.13, 0, .32), Vector3(.14, 0, -.22)]],
		[1.00, "reto", Vector3(0, .3, 1), Vector3(0, -1, .3), [Vector3(.08, -.1, 0), Vector3(0, -.05, .04), Vector3(-.26, 1.2, .26), Vector3(.2, 1.24, .32), Vector3(-.13, 0, .14), Vector3(.13, 0, -.08)]]],
}
# Na câmera: x direita, y cima, -z frente. Um lugar só, o da mão.
const PERTO := {
	J.DIREITA: [
		[0.00, "chega", Vector3(-.2, .9, -.3), Vector3(-.8, -.2, -.5), [Vector3(.42, -.26, -.73)]],
		[0.20, "sai", Vector3(.42, .9, .02), Vector3(-.7, .3, -.6), [Vector3(.6, -.06, -.7)]],
		[0.30, "reto", Vector3(.3, .85, -.42), Vector3(-.85, .1, -.5), [Vector3(.46, -.06, -.8)]],
		[0.36, "reto", Vector3(-.42, .6, -.68), Vector3(-.85, -.5, .1), [Vector3(.2, -.16, -.88)]],
		[0.44, "chega", Vector3(-.92, -.05, -.4), Vector3(-.2, -.9, .4), [Vector3(-.16, -.32, -.82)]],
		[0.62, "liso", Vector3(-.9, -.3, -.3), Vector3(0, -.8, .5), [Vector3(-.34, -.42, -.74)]],
		[1.00, "reto", Vector3(-.9, .3, -.3), Vector3(-.3, -.6, .6), [Vector3(-.3, -.42, -.74)]]],
	J.ESQUERDA: [
		[0.00, "chega", Vector3(-.9, .3, -.3), Vector3(-.3, -.6, .6), [Vector3(-.3, -.42, -.74)]],
		[0.20, "sai", Vector3(-.75, .66, .02), Vector3(.5, .5, -.6), [Vector3(-.3, -.2, -.72)]],
		[0.30, "reto", Vector3(-.62, .7, -.38), Vector3(.75, .5, -.4), [Vector3(-.16, -.14, -.82)]],
		[0.36, "reto", Vector3(.18, .66, -.72), Vector3(.95, -.3, .1), [Vector3(.12, -.17, -.9)]],
		[0.44, "chega", Vector3(.88, .12, -.45), Vector3(.3, -.85, .4), [Vector3(.42, -.26, -.84)]],
		[0.62, "liso", Vector3(.85, -.1, -.4), Vector3(.1, -.85, .4), [Vector3(.56, -.34, -.76)]],
		[1.00, "reto", Vector3(.4, .85, -.25), Vector3(-.6, .1, -.8), [Vector3(.52, -.3, -.73)]]],
	J.CIMA: [
		[0.00, "chega", Vector3(.3, .9, -.15), Vector3(-.4, .1, -.9), [Vector3(.5, -.27, -.73)]],
		[0.24, "sai", Vector3(-.3, .92, .28), Vector3(-.1, .3, -.95), [Vector3(.34, .1, -.72)]],
		[0.31, "reto", Vector3(-.16, .96, -.3), Vector3(-.05, -.3, -.95), [Vector3(.27, .08, -.82)]],
		[0.36, "reto", Vector3(-.12, .55, -.82), Vector3(0, -.85, -.5), [Vector3(.18, -.1, -.92)]],
		[0.44, "chega", Vector3(-.16, -.2, -.96), Vector3(0, -.98, .2), [Vector3(.1, -.38, -.9)]],
		[0.74, "liso", Vector3(-.2, -.05, -.97), Vector3(0, -1, .05), [Vector3(.1, -.4, -.86)]],
		[1.00, "reto", Vector3(-.2, .7, -.65), Vector3(-.4, -.6, -.7), [Vector3(.32, -.38, -.76)]]],
	J.ESTOCADA: [
		[0.00, "chega", Vector3(-.2, .3, -.93), Vector3(0, -1, -.3), [Vector3(.42, -.3, -.7)]],
		[0.24, "sai", Vector3(-.12, .16, -.97), Vector3(0, -1, -.16), [Vector3(.5, -.26, -.36)]],
		[0.36, "chega", Vector3(-.16, .12, -.98), Vector3(0, -1, -.12), [Vector3(.2, -.2, -1.22)]],
		[0.52, "liso", Vector3(-.16, .12, -.98), Vector3(0, -1, -.12), [Vector3(.21, -.21, -1.18)]],
		[1.00, "reto", Vector3(-.2, .3, -.93), Vector3(0, -1, -.3), [Vector3(.42, -.3, -.7)]]],
	J.PANCADA: [
		[0.00, "chega", Vector3(.05, .98, -.15), Vector3(-.7, 0, -.7), [Vector3(.42, -.26, -.73)]],
		[0.22, "sai", Vector3(.12, .95, .2), Vector3(-.6, .2, -.8), [Vector3(.46, -.02, -.72)]],
		[0.36, "reto", Vector3(-.15, .6, -.78), Vector3(-.5, -.7, -.45), [Vector3(.2, -.12, -.9)]],
		[0.46, "chega", Vector3(-.55, .05, -.83), Vector3(-.45, -.85, .25), [Vector3(0, -.32, -.86)]],
		[0.62, "liso", Vector3(-.55, 0, -.84), Vector3(-.45, -.86, .25), [Vector3(0, -.36, -.84)]],
		[1.00, "reto", Vector3(-.05, .95, -.3), Vector3(-.75, -.2, -.6), [Vector3(.38, -.32, -.74)]]],
	J.SOCO: [
		[0.00, "chega", Vector3(0, 1, 0), Vector3(1, 0, 0), [Vector3(.4, -.28, -.72)]],
		[0.20, "sai", Vector3(0, 1, 0), Vector3(1, 0, 0), [Vector3(.52, -.26, -.42)]],
		[0.36, "chega", Vector3(0, 1, 0), Vector3(1, 0, 0), [Vector3(.04, -.12, -1.12)]],
		[0.50, "liso", Vector3(0, 1, 0), Vector3(1, 0, 0), [Vector3(.06, -.14, -1.06)]],
		[1.00, "reto", Vector3(0, 1, 0), Vector3(1, 0, 0), [Vector3(.4, -.3, -.74)]]],
}

var peso := 0.0           # 0 = pose de sempre, 1 = só o golpe
var lamina := Quaternion()  # leva o cabo (+Y) e o fio (+X) do modelo pro lugar
var lugares: Array = []
var _tabela: Dictionary
var _numero := -1
var _antes_lamina := Quaternion()
var _antes: Array = []

func _init(tabela: Dictionary) -> void:
	_tabela = tabela

func passar(dt: float, golpe: Golpe) -> void:
	if golpe == null or not golpe.ativo():
		peso = maxf(0.0, peso - dt / SOLTA_S)
		return
	if golpe.numero != _numero:
		_numero = golpe.numero
		_antes = lugares if peso > 0 else []
		_antes_lamina = lamina
	_achar(_tabela[golpe.jeito], golpe.p)
	peso = minf(1.0, peso + dt / CHEGA_S)
	if not _antes.is_empty():
		var quanto := smoothstep(0.0, EMENDA, golpe.p)
		lamina = _antes_lamina.slerp(lamina, quanto)
		for i in lugares.size():
			lugares[i] = _antes[i].lerp(lugares[i], quanto)

func _achar(quadros: Array, p: float) -> void:
	var i := 0
	while i < quadros.size() - 2 and p >= quadros[i + 1][0]:
		i += 1
	var a: Array = quadros[i]
	var b: Array = quadros[i + 1]
	var u := clampf((p - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	match a[1]:
		"sai":
			u = u * u
		"chega":
			u = 1.0 - (1.0 - u) * (1.0 - u)
		"liso":
			u = smoothstep(0.0, 1.0, u)
	lamina = _giro(a).slerp(_giro(b), u)
	var antes: Array = quadros[maxi(i - 1, 0)][4]
	var depois: Array = quadros[mini(i + 2, quadros.size() - 1)][4]
	lugares = []
	for k in a[4].size():
		# curva, e não reta: a mão faz arco
		lugares.append((a[4][k] as Vector3).cubic_interpolate(b[4][k], antes[k], depois[k], u))

static func _giro(quadro: Array) -> Quaternion:
	var cabo: Vector3 = quadro[2].normalized()
	var fio: Vector3 = (quadro[3] - cabo * cabo.dot(quadro[3])).normalized()
	return Quaternion(Basis(fio, cabo, fio.cross(cabo)))

# Dobra um membro de dois ossos (a em cima, b embaixo, pendurados em -Y) até a ponta chegar em `alvo`.
# `pra` é o lado do cotovelo ou do joelho; dobra = -1 no braço, 1 na perna. Tudo no espaço do pai de `cima`.
static func alcancar(cima: Node3D, baixo: Node3D, a: float, b: float, alvo: Vector3, pra: Vector3, dobra: float, quanto: float) -> void:
	var falta := alvo - cima.position
	var d := clampf(falta.length(), absf(a - b) + 0.02, a + b - 0.002)
	var angulo := (PI - acos(clampf((a * a + b * b - d * d) / (2.0 * a * b), -1.0, 1.0))) * dobra
	var ponta := Vector3(0, -a - b * cos(angulo), -b * sin(angulo)).normalized()
	var rumo := falta.normalized()
	var eixo := (rumo.cross(pra) * -dobra).normalized()
	var giro := Basis(eixo, rumo, eixo.cross(rumo)) * Basis(Vector3.RIGHT, ponta, Vector3.RIGHT.cross(ponta)).transposed()
	cima.quaternion = cima.quaternion.slerp(Quaternion(giro.orthonormalized()), quanto)
	baixo.rotation.x = lerpf(baixo.rotation.x, angulo, quanto)

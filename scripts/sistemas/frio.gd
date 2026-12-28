extends RefCounted
class_name Frio
# Onde faz frio e o que protege. A conta do calor é do Status.

const ALTURA := 41.0  # o pé da neve, na serra
const AVISA_EM := 35.0
const FORNALHA := 4.5  # m até onde uma acesa esquenta

static func aqui(p: Vector3) -> bool:
	return p.y >= ALTURA and Jogo.mundo.bioma(p) == Terreno.Bioma.SERRA or _gelada(p) != null

# A dungeon de gelo (`frio`, em data/masmorras.json) em que se está, numa sala de gelo; nas de brasa, lá embaixo, não faz frio. null = não.
static func _gelada(p: Vector3) -> Masmorra:
	var onde := p + Vector3.UP * 0.5
	for m in Jogo.masmorras.lista if Jogo.masmorras != null else []:
		if m.caixa.has_point(onde) and m.dados().get("frio", false):
			var k := m.sala_em(onde)
			return m if k >= 0 and not ChaoDaSala.de(m.planta.salas[k].desenho, m.planta.salas[k].giro).quente else null
	return null

# Só do jogador desta máquina, a cada quadro.
static func passar(j: Jogador, dt: float) -> void:
	var frio := aqui(j.corpo.position)
	var gelo_no_pe := j.status.males.tem(&"lento") and j.status.males.veio == &"gelo"
	if not frio and j.status.calor >= 100.0 and not gelo_no_pe:
		return
	var fogo := false
	if Jogo.construcao != null:
		fogo = Jogo.construcao.estacoes_perto(j.corpo.position).has(&"fire") or _fornalha_acesa(j.corpo.position)
	fogo = fogo or Jogo.covil != null and Jogo.covil.aquece(j.corpo.position) or Jogo.redutos != null and Jogo.redutos.aquece(j.corpo.position)
	var gelada := _gelada(j.corpo.position)
	fogo = fogo or gelada != null and gelada.vivas != null and gelada.vivas.moveis.any(func(m: MovelDeMasmorra) -> bool: return m.tipo == "braseiro" and m.position.distance_to(j.corpo.position) <= FORNALHA)
	if fogo:
		j.status.males.esquentar()
	var antes := j.status.calor
	j.status.sentir(dt, frio, Dados.item(j.mao()).has("quente") or Dados.item(j.segunda()).has("quente"), fogo, j.vestido())
	if antes >= AVISA_EM and j.status.calor < AVISA_EM:
		Eventos.aviso.emit("Você está congelando. " + ("Chegue perto de um braseiro" if gelada != null else "Acenda uma fogueira ou desça"))

static func _fornalha_acesa(p: Vector3) -> bool:
	return Jogo.fabrica != null and Jogo.construcao.todas().any(func(e: Estrutura) -> bool:
		return e.tipo in Maquina.FORNALHAS and e.position.distance_to(p) <= FORNALHA and Jogo.fabrica.trabalhando(e))

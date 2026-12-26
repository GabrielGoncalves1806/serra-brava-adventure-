extends RefCounted
class_name Frio
# Onde faz frio e o que protege. A conta do calor é do Status.

const ALTURA := 41.0  # o pé da neve, na serra
const AVISA_EM := 35.0
const FORNALHA := 4.5  # m até onde uma acesa esquenta

static func aqui(p: Vector3) -> bool:
	return p.y >= ALTURA and Jogo.mundo.bioma(p) == Terreno.Bioma.SERRA

# Só do jogador desta máquina, a cada quadro.
static func passar(j: Jogador, dt: float) -> void:
	var frio := aqui(j.corpo.position)
	if not frio and j.status.calor >= 100.0:
		return
	var fogo := false
	if Jogo.construcao != null:
		fogo = Jogo.construcao.estacoes_perto(j.corpo.position).has(&"fire") or _fornalha_acesa(j.corpo.position)
	fogo = fogo or Jogo.covil != null and Jogo.covil.aquece(j.corpo.position)
	var antes := j.status.calor
	j.status.sentir(dt, frio, Dados.item(j.mao()).has("quente") or Dados.item(j.segunda()).has("quente"), fogo, j.vestido())
	if antes >= AVISA_EM and j.status.calor < AVISA_EM:
		Eventos.aviso.emit("Você está congelando. Acenda uma fogueira ou desça")

static func _fornalha_acesa(p: Vector3) -> bool:
	return Jogo.fabrica != null and Jogo.construcao.todas().any(func(e: Estrutura) -> bool:
		return e.tipo in Maquina.FORNALHAS and e.position.distance_to(p) <= FORNALHA and Jogo.fabrica.trabalhando(e))

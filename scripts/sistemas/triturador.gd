extends Maquina
class_name Triturador
# Mói o minério, um por vez, e às vezes sai em dobro. O ponteiro da roleta é o sorteio: a volta vai de 0 a 1, e de 0 até a `chance` é a fatia do dobro.

const MOI := {"cobre": "cobre_triturado", "estanho": "estanho_triturado", "ferro": "ferro_triturado"}
const LEVA_S := 2.0
const MENOS := 0.25    # a chance sem nada sobrando na rede
const MAIS := 0.5      # e com SOBRA ou mais
const SOBRA := 4
const VOLTAS := 3      # do ponteiro, por minério
const PARA := 0.85     # do caminho: daí até o fim ele já está parado, e dá pra ler

var chance := MENOS    # quem diz é a Fabrica, a cada passo
var dobrou := false    # o último que saiu
var moidos := 0        # quantos já saíram: é como o desenho sabe que saiu mais um
var sorte := RandomNumberGenerator.new()
var _dado := 0.0       # onde o ponteiro vai parar com o de agora
var _caiu := 0.75      # e onde parou com o último

func _init() -> void:
	super("triturador")
	_dado = sorte.randf()

static func chance_com(r: Rede) -> float:
	return MENOS if r == null else lerpf(MENOS, MAIS, clampf((r.gera - r.usa) / float(SOBRA), 0.0, 1.0))

static func por_cento(quanto: float) -> String:
	return "%d%%" % roundi(quanto * 100.0)

# Pra tela: a chance, e o que falta pra ela subir.
static func dizer(r: Rede) -> String:
	var falta := SOBRA - (clampi(r.gera - r.usa, 0, SOBRA) if r != null else 0)
	if r != null and r.falta():
		falta += r.usa - r.gera
	return "Sai em dobro: %s\n%s" % [por_cento(chance_com(r)), "Mais sorte que isso ele não tem" if falta == 0 else "Com mais %d de força sobrando na rede, vai a %s" % [falta, por_cento(MAIS)]]

# Que minério está nos dentes dele. &"" = nenhum.
func moendo() -> StringName:
	return &"" if fazendo() == &"" else StringName(MOI.find_key(String(fazendo())))

# 0 a 1: em que ponto da volta o ponteiro está. Abaixo da `chance`, está na fatia do dobro.
func ponteiro() -> float:
	var k := 1.0 - pow(1.0 - minf(1.0, feito() / PARA), 3.0)
	return fposmod(_caiu + (VOLTAS + fposmod(_dado - _caiu, 1.0)) * k, 1.0)

func _vezes() -> int:
	dobrou = _dado < chance
	moidos += 1
	_caiu = _dado
	_dado = sorte.randf()
	if dobrou:
		Eventos.automatizou.emit("dobrou")
	return 2 if dobrou else 1

# Só começa se couberem os dois.
func _cabe(_r: Dictionary) -> bool:
	return _soma(saida) + 2 <= CABE_PRONTO

func _o_que_falta() -> String:
	return "minério de cobre, estanho ou ferro"

func salvar() -> Dictionary:
	return super().merged({"dado": _dado, "caiu": _caiu})

func carregar(d: Dictionary) -> void:
	super(d)
	_dado = d.get("dado", _dado)
	_caiu = d.get("caiu", _caiu)

extends RefCounted
class_name Pratos
# Comida de fogueira que faz um bem por um tempo. Um por vez: quem guarda qual e quanto falta é o Status.
# efeito = quem pergunta por ele em Status.da(); quanto = por quanto multiplica ("sara": vida por segundo); dura = s. nome = o que se lê na tela; ficha = [nome curto, quanto].
# Nada aqui esquenta (só fogo e casaco), nem faz a arma e a ferramenta renderem mais.

const PRATOS := {
	"espeto_cogumelo": {"efeito": "sara", "quanto": 0.5, "dura": 120.0, "nome": "Sara mais depressa", "ficha": ["Vida", "+30 por min"]},
	"ensopado": {"efeito": "folego", "quanto": 1.4, "dura": 300.0, "nome": "Mais fôlego", "ficha": ["Fôlego", "+40%"]},
	"moqueca": {"efeito": "fome", "quanto": 0.0, "dura": 240.0, "nome": "A fome não cai", "ficha": ["Fome", "parada"]},
	"torta_fruta": {"efeito": "corre", "quanto": 1.15, "dura": 180.0, "nome": "Corre mais", "ficha": ["Corre", "15% mais"]},
	"figo_em_calda": {"efeito": "luta", "quanto": 0.65, "dura": 240.0, "nome": "Rola e defende mais", "ficha": ["Cansa", "35% menos"]},
}

static func e_prato(id: StringName) -> bool:
	return PRATOS.has(String(id))

static func dura(id: StringName) -> float:
	return PRATOS[String(id)]["dura"] if e_prato(id) else 0.0

static func nome(id: StringName) -> String:
	return PRATOS[String(id)]["nome"]

# O que se diz quando ele acaba de comer.
static func frase(id: StringName) -> String:
	return "%s por %d min" % [nome(id), roundi(dura(id) / 60.0)]

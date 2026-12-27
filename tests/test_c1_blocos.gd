extends RefCounted

const CONTRATO := {
	"AR": 0, "GRAMA": 1, "TERRA": 2, "PEDRA": 3, "AGUA": 4,
	"COBRE": 5, "ESTANHO": 6, "FERRO": 7, "RUINA": 8, "NEVE": 9, "LAMA": 10,
	"TABUA": 11, "TIJOLO": 12, "CARVAO": 13, "TRONCO": 14, "BARRO": 15, "LISA": 16,
	"GELO": 18, "BRASA": 19, "QUEIMADA": 20, "AREIA": 21, "TERRA_VERMELHA": 22, "AZULEJO": 23,
}

func test_enum_igual_ao_contrato() -> bool:
	var constantes := (load("res://scripts/mundo/mundo.gd") as GDScript).get_script_constant_map()
	return constantes.get("Bloco") == CONTRATO

func test_jogador_sem_blocos_inventados() -> bool:
	var fonte: String = (load("res://scripts/jogador/jogador.gd") as GDScript).source_code
	for nome in ["FORNO", "MESA_CRAFT", "BAÚ", "interagir_objeto"]:
		if fonte.contains(nome):
			print("jogador.gd ainda cita ", nome)
			return false
	return true

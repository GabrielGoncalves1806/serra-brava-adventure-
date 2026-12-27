extends RefCounted
class_name PlantaDesenhada
# A Planta escrita à mão, em data/plantas.json: cada sala no bloco em que ela fica, com a forma que tiver, e cada porta onde for. Como se escreve está em docs/CONTRATOS.md §PlantaDesenhada.
# x pra direita, z pra baixo (pra frente da dungeon), y pra cima; 0 é a altura do `canto` no mundo.

const LADO := {"norte": Vector2i(0, -1), "leste": Vector2i(1, 0), "sul": Vector2i(0, 1), "oeste": Vector2i(-1, 0)}

# Monta a de uma dungeon. vez ímpar = espelhada.
static func montar(p: Planta, receita: Dictionary, sorte: RandomNumberGenerator, vez: int) -> void:
	var d: Dictionary = Dados.planta(receita["planta"])
	p.livre = true
	p.pe = _ponto(d["escada"])
	var numero := {}
	for s: Dictionary in d["salas"]:
		numero[s["nome"]] = p.salas.size()
		por_sala(p, s, sorte)
		povoar(p.salas[-1], receita, sorte)
	contar_baus(p)
	for v: Dictionary in d["portas"]:
		por_porta(p, numero[v["de"]], numero[v["ate"]], _ponto(v["onde"]), LADO[v["lado"]], Planta.Liga[String(v.get("liga", "aberta")).to_upper()], int(v.get("custa", 1)), v.get("tapa", ""))
	if vez % 2 == 1:
		_espelhar(p)

static func _ponto(l: Array) -> Vector3i:
	return Vector3i(int(l[0]), int(l[1]), int(l[2]))

# Mais uma sala. s: {tipo, onde [x, y, z] do canto do desenho, desenho (um nome, ou vários pra sortear), giro, galho, guarda, inimigos}
static func por_sala(p: Planta, s: Dictionary, sorte: RandomNumberGenerator = null) -> Planta.Sala:
	var nova := Planta.Sala.new()
	nova.tipo = s["tipo"]
	nova.onde = _ponto(s["onde"])
	nova.giro = int(s.get("giro", 0))
	nova.galho = int(s.get("galho", 0))
	nova.guarda = s.get("guarda", "")
	nova.desenho = p._da_sacola("desenho %s" % [s["desenho"]], s["desenho"], sorte) if s["desenho"] is Array else s["desenho"]
	for especie: String in s.get("inimigos", {}):
		nova.inimigos[especie] = int(s["inimigos"][especie])
	p.salas.append(nova)
	return nova

static func por_porta(p: Planta, de: int, ate: int, onde: Vector3i, lado: Vector2i, liga: Planta.Liga, custa := 1, tapa := "") -> void:
	p._ligar(de, ate, Vector2i.ZERO, lado, liga)
	p.portas[-1].onde = onde
	p.portas[-1].custa = custa
	p.portas[-1].tapa = tapa

static func contar_baus(p: Planta) -> void:
	var baus := 0
	for s in p.salas:
		if s.tipo == "tesouro":
			s.bau = baus
			baus += 1

# O bando sorteado da peça dela (`bandos`) ou, sem isso, do galho dela, em quem tranca e não disse o seu.
static func povoar(s: Planta.Sala, receita: Dictionary, sorte: RandomNumberGenerator) -> void:
	if s.tipo != "luta" or not s.inimigos.is_empty():
		return
	var desenho := Dados.salas().find_custom(func(d: Dictionary) -> bool: return d["nome"] == s.desenho)
	var da_peca: Array = receita.get("bandos", {}).get(Dados.salas()[desenho].get("peca", ""), []) if desenho >= 0 else []
	var opcoes: Array = da_peca if not da_peca.is_empty() else receita["inimigos"][mini(s.galho, receita["inimigos"].size() - 1)]
	var bando: Dictionary = opcoes[sorte.randi() % opcoes.size()]
	for especie: String in bando:
		s.inimigos[especie] = int(bando[especie])

# O que está na direita vai pra esquerda.
static func _espelhar(p: Planta) -> void:
	p.pe.x = -p.pe.x
	for s in p.salas:
		s.onde.x = -s.onde.x - ChaoDaSala.de(s.desenho, s.giro).tam.x + 1
		s.giro = (s.giro + 4) % 8
	for v in p.portas:
		v.onde.x = -v.onde.x
		v.lado.x = -v.lado.x

static func salvar(p: Planta) -> Dictionary:
	return {"id": p.id, "livre": true, "caracol": p.caracol, "pe": [p.pe.x, p.pe.y, p.pe.z],
		"salas": p.salas.map(func(s: Planta.Sala) -> Array: return [s.tipo, s.onde.x, s.onde.y, s.onde.z, s.giro, s.galho, s.guarda, s.desenho, s.inimigos, s.bau]),
		"portas": p.portas.map(func(v: Planta.Vao) -> Array: return [v.de, v.ate, v.onde.x, v.onde.y, v.onde.z, v.lado.x, v.lado.y, v.liga, v.custa, v.tapa])}

static func ler(d: Dictionary) -> Planta:
	var p := Planta.new()
	p.id = d["id"]
	p.livre = true
	p.caracol = d.get("caracol", false)
	p.pe = _ponto(d["pe"])
	for l: Array in d["salas"]:
		por_sala(p, {"tipo": l[0], "onde": l.slice(1, 4), "giro": l[4], "galho": l[5], "guarda": l[6], "desenho": l[7], "inimigos": l[8]}).bau = int(l[9])
	for l: Array in d["portas"]:
		por_porta(p, int(l[0]), int(l[1]), _ponto(l.slice(2, 5)), Vector2i(int(l[5]), int(l[6])), int(l[7]) as Planta.Liga, int(l[8]), l[9] if l.size() > 9 else "")
	return p

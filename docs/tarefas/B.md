# B – Micro tarefas

Faça só a tarefa pedida. Não crie teste, não mude outros arquivos, não faça commit.
`jogador.gd` pode passar um pouco de 200 linhas.

## B1 Dia na tela
Pode mexer: `scripts/ui/barra.gd`
Fazer:
- Criar `var _dia := Label.new()` junto das outras variáveis.
- No fim de `montar`: `_dia.position = Vector2(16, 12)` e `add_child(_dia)`.
- No fim de `_process`: `_dia.text = "Dia %d" % (int(Jogo.tempo / Dados.const_("dia_segundos")) + 1)`.
Na mão: aparece "Dia 1" no canto de cima, à esquerda. Um dia dura 4 minutos.
Não fazer: relógio, ícone.

## B2 Luz da fogueira tremendo
Pode mexer: `scripts/sistemas/estrutura.gd`
Fazer:
- Trocar a variável local `luz` de `_visual` por uma da classe: `var _luz: OmniLight3D` (só a fogueira cria).
- Criar a função:

      func _process(dt: float) -> void:
      	super(dt)
      	if _luz != null:
      		_luz.light_energy = 1.0 + 0.2 * sin(Jogo.tempo * 11.0) + 0.1 * sin(Jogo.tempo * 23.0)

Na mão: fabrique e coloque uma fogueira. A luz no chão oscila.
Não fazer: fumaça, partícula, som, mudar o modelo.

## B3 Botão "Mundo novo"
Pode mexer: `scripts/ui/pausa.gd`
Fazer:
- Na lista de botões de `_ready`, entre "Continuar" e "Salvar e sair", entra "Mundo novo".
- O primeiro clique só troca o texto do botão pra "Clique de novo pra confirmar". O segundo clique faz, nesta ordem:
  `Salvar.novo(randi_range(1, 99999))`, `Jogo.pausar(false)`, `get_tree().reload_current_scene()`.
- Em `alternar`, o texto do botão volta a ser "Mundo novo".
Na mão: Esc, Mundo novo, confirmar. Nasce outra ilha, com a mochila vazia. O save antigo vira `save_anterior.json`.
Não fazer: tela inicial, escolher semente, janela de confirmação.

## B4 Dia e noite
Pode mexer: `scripts/nucleo/principal.gd`
Fazer:
- As variáveis locais `sol` e `ambiente` de `_luz` viram da classe: `var _sol: DirectionalLight3D` e `var _ambiente: Environment`.
- Criar a constante `const CEU_NOITE := Color("#0d1526")` e a função:

      func _process(_dt: float) -> void:
      	var dia: float = Dados.const_("dia_segundos")
      	var f := fmod(Jogo.tempo, dia) / dia  # 0 = manhã, 0.65 = anoitece, 1 = manhã de novo
      	var claro := 1.0 - smoothstep(0.60, 0.68, f) + smoothstep(0.94, 0.99, f)
      	var giro := f / 0.65 if f < 0.65 else (1.0 if f < 0.8 else 0.0)
      	_sol.rotation.x = lerpf(-0.5, -2.6, giro)
      	_sol.light_energy = lerpf(0.05, 0.95, claro)
      	_ambiente.ambient_light_energy = lerpf(0.2, 0.55, claro)
      	_ambiente.background_color = CEU_NOITE.lerp(CEU, claro)
      	_ambiente.fog_light_color = _ambiente.background_color

Na mão: com uns 2 minutos e meio de dia o céu escurece, e clareia perto dos 4. De noite ainda dá pra enxergar o chão.
Não fazer: lua, estrelas, lobos.

## B5 Conta de vida e fome
Teste: `tests/test_status.gd`
Pode mexer: `scripts/sistemas/status.gd`
Fazer: criar o arquivo, com `extends Node` e `class_name Status`.
- `var vida := 100.0` e `var fome := 100.0` (100 = de bucho cheio). Os dois ficam sempre entre 0 e 100.
- `func passar(dt: float) -> void`: a fome cai `Dados.const_("fome_por_s")` por segundo. Se a fome estiver em 0, a vida cai `Dados.const_("dano_sem_comida_s")` por segundo. Se a fome estiver acima de 50, a vida sobe 0.6 por segundo.
- `_process(dt)` só chama `passar(dt)`.
- `func comer(id: StringName) -> String`: soma fome e vida pela tabela e devolve "". Se o id não está na tabela, devolve "Isso não é comida". Se fome e vida estão as duas acima de 95, devolve "Tá de bucho cheio". Nesses dois casos não muda nada.

  | id | fome | vida |
  |---|---|---|
  | assada | 45 | 20 |
  | milho | 30 | 7 |
  | batata | 24 | 5 |
  | cenoura | 18 | 4 |
  | fruta | 12 | 3 |
  | carne | 15 | -8 |

- Salvar: em `_ready`, `add_to_group("persistente")`. `id_save()` devolve `&"status"`, `salvar()` devolve `{"vida": vida, "fome": fome}`, e `carregar(d)` lê com `d.get("vida", 100.0)` e `d.get("fome", 100.0)`.
Na mão: nada muda no jogo ainda.
Não fazer: morrer, barra na tela, mexer no jogador.

## B6 Barras de vida e fome
Só faça se `scripts/sistemas/status.gd` existir.
Pode mexer: `scripts/jogador/jogador.gd`, `scripts/ui/barra.gd`
Fazer:
- `jogador.gd`: criar `var status := Status.new()` e pôr `status` na lista de nós que `montar` adiciona com `add_child`.
- `barra.gd`: duas `ProgressBar`, uma pra vida e uma pra fome, no canto de cima à esquerda, em `Vector2(16, 44)` e `Vector2(16, 66)`. Cada uma com tamanho 180×16, `show_percentage = false` e `mouse_filter = Control.MOUSE_FILTER_IGNORE`. Vida com `modulate = Color("#ff6b6b")`, fome com `modulate = Color("#ffb347")`.
- No `_process` de `barra.gd`, `value` de cada uma recebe `jogador.status.vida` e `jogador.status.fome`.
Cuidado: já existe `_vida` em `barra.gd`, que é a vida do bloco. Use `_barra_vida` e `_barra_fome`.
Na mão: as duas barras aparecem cheias e a de fome desce devagar (esvazia em uns 7 minutos e meio).
Não fazer: morrer, ícone, número.

## B7 Comer
Só faça se `jogador.gd` já tiver `status`.
Pode mexer: `scripts/jogador/jogador.gd`
Fazer: em `_agir`, antes do `if` que testa `"quebrar"`, criar este, e o `if` do `"quebrar"` vira `elif`:

      if _espera_golpe <= 0 and Input.is_action_pressed("quebrar") and Dados.item(mao()).has("food"):
      	_espera_golpe = 0.9
      	problema = status.comer(mao())
      	if problema == "":
      		tirar_da_mao()

Na mão: pegue frutas num arbusto com E, espere a fome baixar um pouco, selecione a fruta e clique. A barra sobe e some 1 fruta. Cheio, aparece "Tá de bucho cheio" e não gasta.
Não fazer: animação, som, comer pela mochila.

## B8 Desmaiar e acordar
Pode mexer: `scripts/jogador/jogador.gd`
Fazer: no fim de `_process`, chamar `renascer()` se `status.vida <= 0`. Criar a função:

      func renascer() -> void:
      	corpo.position = Vector3(64.5, corpo.mundo.altura(64, 64), 64.5)
      	corpo.velocidade_y = 0.0
      	status.vida = 100.0
      	status.fome = 50.0
      	Eventos.aviso.emit("Você desmaiou e acordou no centro da ilha")

Na mão: deixe a fome zerar e espere a vida acabar (uns 9 minutos parado). Acorda no centro, com a mochila intacta.
Não fazer: tela de morte, perder item.

## B9 Barriga vazia anda devagar
Pode mexer: `scripts/jogador/jogador.gd`
Fazer: em `_physics_process`, guardar a velocidade numa variável antes de `corpo.mover` e usar ela na chamada:

      	var velocidade := velocidade_correr if correndo else velocidade_andar
      	if status.fome <= 0:
      		velocidade *= 0.7
      	corpo.mover(dir * velocidade, dt)

Na mão: com a barra de fome vazia, o boneco anda mais devagar.
Não fazer: mudar fôlego ou câmera.

## B10 Barra de fôlego
Pode mexer: `scripts/ui/barra.gd`
Fazer: criar `_barra_folego`, igual à `_barra_fome`, em `Vector2(16, 88)`, com `modulate = Color("#7bd88f")` e `max_value = jogador.estamina_max`. No `_process`, `value` recebe `jogador.estamina`.
Na mão: segure Shift andando. A barra verde desce, e volta quando para.
Não fazer: ícone, número.

## B11 Canteiro existe
Pode mexer: `scripts/mundo/modelos.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/construcao.gd`
Fazer:
- `modelos.gd`, dentro de `PARTES`:

      	"canteiro": [[1, .12, 1, 0, .06, 0, "#5a3d26"], [.9, .06, .14, 0, .14, -.3, "#6d4a30"],
      		[.9, .06, .14, 0, .14, 0, "#6d4a30"], [.9, .06, .14, 0, .14, .3, "#6d4a30"]],

- `estrutura.gd`, dentro de `ESTRUTURAS` (sem `altura`, porque dá pra pisar em cima):

      	"canteiro": {"nome": "canteiro", "vida": 3, "ferramenta": "hoe", "solta": {}, "caixa": Vector3(1, .3, 1)},

- `construcao.gd`, em `pode_colocar`: trocar `["altura"]` por `.get("altura", 1)`.
Na mão: nada muda no jogo ainda.
Não fazer: receita, item de canteiro, plantar.

## B12 Enxada faz canteiro
Só faça se `"canteiro"` existir em `estrutura.gd`.
Pode mexer: `scripts/jogador/interacao.gd`, `scripts/jogador/jogador.gd`
Fazer:
- `interacao.gd`, função nova:

      func arar() -> String:
      	var chao: Vector3i = jogador.alvo["bloco"]
      	if not jogador.corpo.mundo.bloco(chao) in [Mundo.Bloco.TERRA, Mundo.Bloco.GRAMA]:
      		return "Só dá pra plantar na terra"
      	var p := chao + Vector3i.UP
      	var problema: String = Jogo.construcao.pode_colocar(&"canteiro", p)
      	if problema == "":
      		Jogo.construcao.colocar(&"canteiro", p, 0)
      	return problema

- `jogador.gd`, em `_agir`, logo depois do bloco que come (`has("food")`) e antes do `elif` que bate:

      	elif _espera_golpe <= 0 and Input.is_action_pressed("quebrar") and mao() == &"enxada" and alvo.get("normal") == Vector3i.UP:
      		_espera_golpe = ENTRE_GOLPES
      		_golpe = 1.0
      		problema = interacao.arar()

Na mão: fabrique a enxada, mire no chão e clique. Aparece terra arada. Bater no canteiro desmancha ele.
Não fazer: plantar, gastar a enxada.

## B13 Planta que cresce e fica salva
Só faça se `"canteiro"` existir em `estrutura.gd`.
Teste: `tests/test_plantacao.gd`
Pode mexer: `scripts/sistemas/estrutura.gd`, `scripts/sistemas/construcao.gd`
Fazer:
- `estrutura.gd`, junto das outras variáveis:

      const COR_PLANTA := {"cenoura": "#e8803a", "batata": "#c9a66b", "milho": "#ffd23f"}
      var cultura := ""  # "" = canteiro vazio
      var plantado_em := 0.0
      var _planta: MeshInstance3D

- `estrutura.gd`, funções novas:

      func plantar(nova: String, quando: float) -> void:
      	cultura = nova
      	plantado_em = quando
      	if _planta == null:
      		_planta = MeshInstance3D.new()
      		add_child(_planta)
      	_planta.mesh = Malha.voxels([[.12, .5, .12, 0, .35, 0, "#4c9044"], [.5, .1, .12, 0, .4, 0, "#5fa850"], [.22, .24, .22, 0, .66, 0, COR_PLANTA[cultura]]])

      # 0 = acabou de plantar, 1 = pronto pra colher
      func crescimento() -> float:
      	if cultura == "":
      		return 0.0
      	return clampf((Jogo.tempo - plantado_em) / float(Dados.const_("cultura_segundos")[cultura]), 0.0, 1.0)

- `estrutura.gd`, no fim de `_process`:

      	if _planta != null:
      		_planta.visible = cultura != ""
      		_planta.scale = Vector3.ONE * lerpf(0.25, 1.0, crescimento())

- `construcao.gd`, em `salvar`: a lista de cada construção ganha `e.cultura` e `e.plantado_em` no fim, depois de `e.giro`.
- `construcao.gd`, em `carregar`, logo depois do `colocar(...)` e dentro do mesmo `if` (save antigo só tem 5 valores):

      			if c.size() > 5 and c[5] != "":
      				em(Vector3i(int(c[1]), int(c[2]), int(c[3]))).plantar(c[5], float(c[6]))

Na mão: nada muda no jogo ainda.
Não fazer: usar a semente, colher.

## B14 Semear
Só faça se `estrutura.gd` tiver a função `plantar`.
Pode mexer: `scripts/jogador/interacao.gd`, `scripts/jogador/jogador.gd`
Fazer:
- `interacao.gd`, função nova:

      func semear() -> String:
      	var canteiro: Estrutura = jogador.alvo["objeto"]
      	if canteiro.cultura != "":
      		return "Já tem planta aqui"
      	canteiro.plantar(Dados.item(jogador.mao())["seed"], Jogo.tempo)
      	jogador.tirar_da_mao()
      	return ""

- `jogador.gd`, em `_agir`, logo antes do `elif` que bate:

      	elif _espera_golpe <= 0 and Input.is_action_pressed("quebrar") and Dados.item(mao()).has("seed") \
      			and alvo.get("objeto") is Estrutura and alvo["objeto"].tipo == "canteiro":
      		_espera_golpe = ENTRE_GOLPES
      		problema = interacao.semear()

Na mão: com uma semente na mão, clique no canteiro. Some 1 semente e a planta cresce: cenoura 42 s, batata 62 s, milho 88 s.
Não fazer: colher, regar.

## B15 Colher
Só faça se `interacao.gd` tiver a função `semear`.
Pode mexer: `scripts/sistemas/estrutura.gd`
Fazer:
- No começo de `texto_acao`:

      	if tipo == "canteiro":
      		return "Colher " + cultura if crescimento() >= 1.0 else ""

- No começo de `interagir`:

      	if tipo == "canteiro":
      		if crescimento() >= 1.0:
      			Jogo.drops.soltar(StringName(cultura), int(Dados.const_("colheita")[cultura]), position + Vector3.UP)
      			Jogo.drops.soltar(StringName("semente_" + cultura), 1, position + Vector3.UP)
      			cultura = ""
      		return

Na mão: quando a planta termina de crescer, aparece "E · Colher". Cai a comida e 1 semente, e o canteiro fica livre pra plantar de novo.
Não fazer: estragar planta, adubo.

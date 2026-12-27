# Y – A ilha do cânion

Pedido do dono em 27/12/2026, na noite das novidades: "biomas novos [...] coisas tipo as ravinas do minecraft, enfim, da um grau ai". Das ideias, a mais votada foi a do cânion: terra vermelha em faixas, mesas de topo reto, um arco furado, e um cânion fundo com uma ponte de corda. Quem já joga também ganha a ilha, e nada do que é de alguém muda de lugar.

## Y1 A ilha aparece: a forma, a areia e a terra vermelha
Ler: CONTRATOS §Blocos, da §Trecho à §Barco, §Terreno.
Teste: `tests/test_canion.gd`, `tests/test_c1_blocos.gd`, `tests/test_paridade.gd`
Pode mexer: `scripts/mundo/canion.gd`, `scripts/mundo/canion.gd.uid`, `tests/test_canion.gd.uid`, `scripts/mundo/ilha.gd`, `scripts/mundo/ilhas.gd`, `scripts/mundo/arquipelago.gd`, `scripts/mundo/horizonte.gd`, `scripts/mundo/terreno.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/gerador.gd`, `scripts/mundo/formas.gd`, `scripts/mundo/lascas.gd`, `scripts/mundo/amostra.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/mundo/chao.gdshader`, `scripts/mundo/chao_leve.gdshader`, `scripts/nucleo/Salvar.gd`, `scripts/sistemas/clima.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/sombra.gd`, `data/itens.json`, `referencia/chao_leve.py`, `referencia/chao/lascas.png`, `referencia/chao/placas.png`, `referencia/chao/suave.png`, `referencia/chao/antigo.png`, `assets/chao_leve.png`, `assets/chao_leve.png.import`, `assets/icones/areia.png`, `assets/icones/areia.png.import`, `assets/icones/terra_vermelha.png`, `assets/icones/terra_vermelha.png.import`, `docs/CONTRATOS.md`
Fazer:
- A ilha no canto do mundo oposto ao da Terra Grande, com o cânion virado pra casa. As outras três não saem do lugar.
- Três mesas de topo reto em alturas diferentes, uma com o arco furado; pedras finas de chapéu; praia de areia em rampa; o mar entrando no cânion até uma praia de dentro, e o resto dele seco até o outro lado. Da praia se sobe a pé na mesa mais alta.
- Areia e terra vermelha se pegam e se põem. A terra vermelha muda de cor com a altura, em faixas: a parede que a pessoa levanta com ela também sai em faixas.
- De longe, a silhueta é dela mesma: topo reto, parede em pé, faixas e o arco vazado.
- Partida antiga: ela entra se não tem nada de ninguém no quadrado dela. Se tem, ali continua mar, e o jogo olha de novo na próxima vez que abrir. Depois que entrou, não sai mais.
Pronto quando: os testes passam, e ela é bonita do barco, de cima da mesa e do fundo do cânion, no PC e na pintura do celular.
Não fazer: regra de calor, planta, ponte, baú e bicho novo (são as próximas).

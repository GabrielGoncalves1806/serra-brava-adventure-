# E – M9, primeira parte (Ruínas e diário)

Só o que **não depende** das decisões em aberto (o prêmio das dungeons e o peso do combate). Nada aqui fala de portal nem de magia. As dungeons vêm depois da decisão do dono.

## E1 Ruínas
Ler: CONTRATOS §Terreno, §Ruinas.
Teste: `tests/test_ruinas.gd`
Pode mexer: `scripts/mundo/ruinas.gd`, `scripts/mundo/terreno.gd`, `scripts/mundo/gerador.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/objetos.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/chao.gdshader`, `scripts/mundo/lascas.gd`, `scripts/jogador/acoes.gd`, `scripts/nucleo/principal.gd`, `scripts/nucleo/Eventos.gd`, `scripts/sistemas/construcao.gd`, `scripts/sistemas/sons.gd`, `assets/modelos/menir.glb`, `assets/modelos/menir.glb.import`, `referencia/modelos/menir.json`, `assets/modelos/menir_2.glb`, `assets/modelos/menir_2.glb.import`, `referencia/modelos/menir_2.json`, `assets/modelos/altar.glb`, `assets/modelos/altar.glb.import`, `referencia/modelos/altar.json`, `assets/modelos/coluna.glb`, `assets/modelos/coluna.glb.import`, `referencia/modelos/coluna.json`, `assets/modelos/coluna_quebrada.glb`, `assets/modelos/coluna_quebrada.glb.import`, `referencia/modelos/coluna_quebrada.json`, `assets/modelos/tenda_rasgada.glb`, `assets/modelos/tenda_rasgada.glb.import`, `referencia/modelos/tenda_rasgada.json`, `assets/modelos/fogueira_velha.glb`, `assets/modelos/fogueira_velha.glb.import`, `referencia/modelos/fogueira_velha.json`, `assets/modelos/ossada.glb`, `assets/modelos/ossada.glb.import`, `referencia/modelos/ossada.json`, `assets/modelos/mesa_velha.glb`, `assets/modelos/mesa_velha.glb.import`, `referencia/modelos/mesa_velha.json`, `assets/modelos/pagina.glb`, `assets/modelos/pagina.glb.import`, `referencia/modelos/pagina.json`
Fazer:
- Cinco ruínas por ilha: círculo de pedras (campo), casa caída (mata), torre quebrada (serra), templo afundado (pântano) e um acampamento igual ao do jogador, longe de tudo.
- Parede de bloco de ruína (com musgo, dá pra quebrar) e o resto low poly. O chão em volta fica plano e sem árvore.
- Quatro têm baú com achados, sorteados pela semente. Baú aberto continua como ficou.
- Uma página do diário em cada, e a sexta no fundo da caverna mais funda.
Na mão: ache a torre.
Não fazer: inimigo, armadilha, peça de portal.

## E2 Diário
Teste: `tests/test_diario.gd`
Pode mexer: `data/diario.json`, `scripts/ui/tela_diario.gd`, `scripts/ui/mochila.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/nucleo/principal.gd`, `scripts/nucleo/Dados.gd`, `scripts/nucleo/Eventos.gd`
Fazer: E numa página abre a leitura. As achadas ficam numa aba da mochila, pra reler. Cada uma dá uma pista de onde está outra.
**O texto é rascunho e espera a aprovação do dono.**
Não fazer: voz, tradução.

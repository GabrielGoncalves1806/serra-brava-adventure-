# I – M7b (Biomas)

A ilha passa de 128 × 128 pra 256 × 256 m, com quatro biomas. **Cada bioma tem algo que só existe nele**, senão é troca de cor.
No meio, sempre campo. Em volta, serra, mata e pântano, um terço da ilha cada, em ordem e giro sorteados. O rio nasce no pé da serra, passa a uns 15 m do começo e deságua no pântano.
Visual: chão em blocos, todo o resto low poly.

## I1 Ilha grande
Ler: CONTRATOS §Mundo, §Gerador, §Terreno, §Persistência.
Teste: `tests/test_ilha_grande.gd`, `tests/test_terreno.gd`, `tests/test_c1_gerador.gd`, `tests/test_gerador.gd`, `tests/test_rio.gd`, `tests/test_veios.gd`, `tests/test_visao_mundo.gd`, `tests/test_salvar.gd`, `tests/test_partida.gd`, `tests/test_partidas.gd`, `tests/test_mochila.gd`, `tests/test_paridade.gd`
Pode mexer: `scripts/mundo/terreno.gd`, `scripts/mundo/ruido.gd`, `scripts/mundo/rio.gd`, `scripts/mundo/perto_primeiro.gd`, `scripts/mundo/gerador.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/objetos.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/relva.gd`, `scripts/mundo/agua.gdshader`, `scripts/mundo/chao.gdshader`, `scripts/jogador/pessoa.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/interacao.gd`, `scripts/nucleo/Salvar.gd`, `scripts/nucleo/principal.gd`, `scripts/ui/menu.gd`, `scripts/mundo/lascas.gd`, `scripts/mundo/relva.gdshader`
Fazer:
- `Terreno` diz altura, bioma e rio de cada coluna; o `Gerador` vira isso em bloco e objeto. Blocos novos: `NEVE` e `LAMA`.
- Serra alta (uns 20 blocos) e com neve em cima; pântano rente à água e cheio de poça; mata e campo como o chão de hoje.
- Ferro só na serra.
- Montar primeiro o que está perto do jogador e o resto aos poucos, sem travar.
- O save guarda a posição do bloco no mapa, então partida de ilha pequena não abre mais. Aparece na lista com o motivo, e o arquivo fica intacto.
Na mão: crie um mundo e ande do centro até cada bioma.
Não fazer: caverna, praia.

## I2 Cara de cada bioma
Teste: `tests/test_natureza.gd`
Pode mexer: `scripts/mundo/gerador.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/objetos.gd`, `scripts/mundo/arvore_caindo.gd`, `scripts/mundo/lascas.gd`, `scripts/mundo/relva.gd`, `scripts/mundo/relva.gdshader`, `scripts/mundo/chao.gdshader`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/modelos.gd`, `scripts/sistemas/sons.gd`, `scripts/sistemas/status.gd`, `data/itens.json`, `data/receitas.json`, os modelos novos em `assets/modelos/` e `referencia/modelos/`, os ícones deles em `assets/icones/`
Fazer:
- Mata: árvore alta e fechada, samambaia, tronco caído e **cogumelo** (comida).
- Serra: pinheiro e pedra com neve, e o **ferro**.
- Pântano: árvore retorcida e a **flor-lanterna**, que brilha. Com ela se faz **remédio** na fogueira.
- A cor da grama muda de um bioma pro outro sem emenda.
Não fazer: magia.

## I3 Clima
Teste: `tests/test_clima.gd`
Pode mexer: `scripts/sistemas/clima.gd`, `scripts/nucleo/principal.gd`, `scripts/sistemas/lobo.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/relogio.gd`
Fazer: a luz, a neblina e o ar mudam devagar conforme o bioma em que se está. Mata escura até de dia, e com lobo de dia; neve caindo na serra; névoa e vaga-lume no pântano.
Não fazer: chuva, estação do ano.

## I4 Frio
Teste: `tests/test_frio.gd`
Pode mexer: `scripts/sistemas/status.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/boneco.gd`, `scripts/ui/barra.gd`, `scripts/ui/mochila.gd`, `scripts/ui/dicas.gd`, `scripts/sistemas/animal.gd`, `data/itens.json`, `data/receitas.json`, os modelos e ícones de `pele` e `casaco`
Fazer (decidido pelo dono em 24/12/2026):
- Barra de calor, só na neve. Dura 1 minuto; acabou, perde vida aos poucos.
- Tocha na mão faz durar o dobro. Perto de fogueira ou fornalha, enche.
- Bicho solta pele. Com pele se faz o casaco; com ele na mochila, não sente frio, e o boneco aparece de casaco.
Não fazer: calor, outras roupas.

# K – M8 (Cavar)

Embaixo da ilha tem salas em três andares, ligadas por túneis em que dá pra andar. Mais fundo, mais escuro e mais rico. Substitui o `M8.md`.

## K1 Cavernas
Ler: CONTRATOS §Terreno, §Gerador, §Cavernas.
Teste: `tests/test_cavernas.gd`
Pode mexer: `scripts/mundo/cavernas.gd`, `scripts/mundo/tuneis.gd`, `scripts/mundo/terreno.gd`, `scripts/mundo/gerador.gd`
Fazer:
- De 4 a 6 bocas por ilha, no campo, na mata e na serra. Nenhuma a menos de 16 m do começo, e pelo menos uma a menos de 75 m dele.
- Três andares de salas (raso, médio, fundo), todas ligadas, com chão que sobe e desce um bloco por vez.
- Fora as bocas, sobra rocha entre a caverna e a superfície, e nunca encosta em água.
Na mão: entre numa boca e ache a saída por outra.
Não fazer: lago, lava, bicho de caverna.

## K2 Escuro de verdade
Teste: `tests/test_escuro.gd`
Pode mexer: `scripts/mundo/mundo.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/chao.gdshader`, `scripts/mundo/malha.gd`, `scripts/mundo/modelo.gdshader`, `scripts/mundo/luz_do_ceu.gdshaderinc`, `scripts/ui/retrato.gd`, `scripts/jogador/jogador.gd`, `scripts/sistemas/fogo.gd`, `scripts/sistemas/clima.gd`, `scripts/sistemas/sons.gd`, `referencia/sons/gerar.py`, `assets/sons/caverna.ogg`, `assets/sons/caverna.ogg.import`
Fazer: a luz do dia não entra na rocha: o que está fundo só aparece com tocha, fogo ou cristal. Vale pro chão, pros objetos, pros bichos e pro boneco. Embaixo da terra o ar é preto e se ouve goteira.
Na mão: entre sem tocha.
Não fazer: monstro no escuro.

## K3 Veio pobre, normal e rico
Teste: `tests/test_riqueza.gd`, `tests/test_veios.gd`, `tests/test_paridade.gd`
Pode mexer: `scripts/mundo/gerador.gd`, `scripts/mundo/cavernas.gd`, `scripts/mundo/objetos.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/lascas.gd`, `scripts/sistemas/sons.gd`, os modelos `veio_*_pobre` e `veio_*_rico`
Fazer (ideia do dono): o pobre dá 2, o normal 4 e o rico 9, e dá pra ver qual é qual de longe. Na superfície, quase todo pobre. Embaixo: cobre raso, estanho no meio, ferro no fundo, e quanto mais fundo mais rico. Veio minerado não volta.
Não fazer: minério novo.

## K4 Tocha na parede, cristal e lampião
Ler: CONTRATOS §Construcao.
Teste: `tests/test_luz_colocada.gd`
Pode mexer: `scripts/sistemas/estrutura.gd`, `scripts/sistemas/construcao.gd`, `scripts/sistemas/fogo.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/boneco.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/gerador.gd`, `scripts/mundo/cavernas.gd`, `scripts/mundo/obras.gd`, `scripts/mundo/lascas.gd`, `scripts/sistemas/sons.gd`, `data/itens.json`, `data/receitas.json`, os modelos e ícones de `cristal`, `cristal_luz` e `lampiao`
Fazer: tocha e lampião se colocam no chão ou na parede e iluminam. Tirou o bloco que segura, eles caem. No fundo nasce **cristal**, que com ferro vira **lampião**: ilumina mais longe que a tocha, na mão ou no lugar.
Não fazer: tocha que apaga.

## K5 Enfeite de caverna
Pode mexer: `scripts/mundo/grutas.gd`, `scripts/mundo/cavernas.gd`, `scripts/nucleo/principal.gd`, os modelos `estalactite*`, `estalagmite*`, `cogumelo_luz` e `arco_pedra`
Fazer: estalactite no teto, estalagmite no chão, cogumelo que brilha, e um arco de pedra em cada boca, que se vê de longe.
Não fazer: colher.

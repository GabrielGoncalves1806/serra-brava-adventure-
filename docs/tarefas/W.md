# W – Construir com blocos

Pedido do dono em 26/12/2026: "construcao acho que vamos pelo caminho dos blocos ta, melhor, faz aquele esquema que a gente viu de pilares, e o player usa a criatividade". As peças prontas ele achou bonitas, "mas não tão legal". Madeira clara, viga escura e telha avermelhada, que é do que ele gostou.

## W1 A parede de bloco se emenda sozinha
Ler: CONTRATOS §Blocos, §MalhaChunk, §Cristais.
Teste: `tests/test_vigamento.gd`, `tests/test_c1_blocos.gd`, `tests/test_carvao.gd`
Pode mexer: `scripts/mundo/vigamento.gd`, `scripts/mundo/vigamento.gd.uid`, `scripts/mundo/formas.gd`, `scripts/mundo/formas.gd.uid`, `tests/test_vigamento.gd.uid`, `scripts/mundo/molde.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/ilha.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/mundo/lascas.gd`, `scripts/jogador/acoes.gd`, `scripts/sistemas/sons.gd`, `referencia/chao_leve.py`, `referencia/chao/lascas.png`, `referencia/chao/placas.png`, `referencia/chao/suave.png`, `referencia/chao/antigo.png`, `assets/chao_leve.png`, `assets/chao_leve.png.import`, `docs/CONTRATOS.md`
Fazer:
- Parede de tábua e de tijolo ganha, só no desenho: pilar na quina, no encontro e na ponta, viga no alto e no pé, moldura em volta de vão, e duas vigas na altura do piso de cima. Tirou ou pôs um bloco, tudo se acerta.
- A tábua de lado vira tábua larga, clara, em pé. A do naufrágio passa a ser a `LISA`, sem viga, e solta a mesma coisa.
- Casa não é caverna: por dentro, um andar alto não escurece nem perde o sol.
- Tudo na malha do pedaço, sem nó por bloco, e só olhando os vizinhos.
Pronto quando: o teste passa, e nas fotos não tem quina sem pilar nem viga solta.
Não fazer: telhado, formas, receita, mudar colisão ou save.

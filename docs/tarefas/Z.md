# Z – Opções em abas, e fogo e partículas reduzidos

Pedido do dono em 27/12/2026: "Vale melhorar o menu de configurações, por abas, e ter uma opção de reduzir as animações (fogo, partículas...) pro celular, e pra versão de Pc tbm, vai que rodo em um Pc mais fraco".

## Z1 A tela de opções em quatro abas
Ler: CONTRATOS §Opcoes, o parágrafo da tela de controles.
Teste: `tests/test_abas_das_opcoes.gd`, `tests/test_rolar_lista.gd`, `tests/test_arbusto.gd`, `tests/test_minimapa.gd`, `tests/test_editor_toque.gd`, `tests/test_tela_controles.gd`
Pode mexer: `scripts/ui/tela_opcoes.gd`, `scripts/ui/abas_das_opcoes.gd`, `scripts/ui/abas_das_opcoes.gd.uid`, `scripts/ui/barra_que_rola.gd`, `scripts/ui/barra_que_rola.gd.uid`, `tests/test_abas_das_opcoes.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Quatro abas com o jeito das da Jornada (pasta, a escolhida mais alta e presa na página, cor e desenho de cada uma): **Som** (geral, efeitos, música), **Vídeo** (qualidade, campo de visão, quadros por segundo, medir desempenho), **Jogo** (minimapa, número do golpe, câmera inclina ao rolar), **Controles** (sensibilidade, inverter Y, ver e trocar; no celular, o jeito de tocar e arrumar os botões).
- Troca com clique ou dedo; no controle, LB e RB, com os dois nomes aparecendo dos lados; no teclado, os números 1 a 4, como na Jornada. Com a tela de controles aberta, nada disso troca.
- Abre na última aba que a pessoa usou naquela vez de jogo, na Pausa e no menu.
- No celular nenhuma aba rola, e o painel não muda de tamanho de uma aba pra outra.
- "Medir desempenho" fica embaixo, ao lado de "Voltar", e só aparece na aba Vídeo, dentro da partida.
Pronto quando: os testes passam, e as quatro abas ficam bonitas no PC e no celular, na Pausa e no menu.
Não fazer: a chave de fogo e partículas (é a Z2), opção nova, mudar o que alguma opção faz.

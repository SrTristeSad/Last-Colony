# Last Colony — v0.0.2

Protótipo independente de sobrevivência e gerenciamento isométrico, em Lua e LÖVE 11.x. Código original; sem recursos de terceiros.

## Executar
Instale LÖVE 11.x (https://love2d.org/), clone o repositório e execute `love .` na raiz, ou arraste a pasta para o executável do LÖVE.

## Controles
- WASD/setas: mover na tela.
- E: coletar recurso próximo.
- I/Tab: abrir ou fechar mochila e fabricação.
- Clique: consumir item, equipar ferramenta ou fabricar receita.
- Rodinha: zoom.
- Esc: fechar inventário ou sair.
- R: reiniciar após morrer.

## Versão atual
Mapa isométrico, câmera, colisões, profundidade, coleta, 16 slots com pilhas, fabricação, machado e picareta equipáveis, fome, sede, saúde, alimentos e água. As ferramentas aumentam o rendimento dos recursos correspondentes. A sobrevivência continua enquanto a mochila está aberta. Arte geométrica e animação de caminhada provisórias.

## Estrutura
- `data/`: catálogo de itens e receitas.
- `src/`: mundo, jogador, inventário, sobrevivência, projeção, renderização e interface.
- `tests/`: testes de lógica sem dependência do LÖVE.

Execute `lua tests/test_core.lua` na raiz para testar a lógica básica.

Construção, combate, salvamento, arte final e Android ficam para etapas posteriores. Coordenadas lógicas do mundo são independentes da projeção visual.

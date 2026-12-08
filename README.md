# Last Colony — v0.0.4

Protótipo independente de sobrevivência e gerenciamento isométrico, em Lua e LÖVE 11.x. Código original; sem recursos de terceiros.

## Executar
Instale LÖVE 11.x (https://love2d.org/), clone o repositório e execute `love .` na raiz, ou arraste a pasta para o executável do LÖVE.

## Controles
- WASD/setas: mover na tela.
- E: coletar recurso próximo.
- I/Tab: abrir ou fechar mochila e fabricação.
- Clique: consumir item, equipar ferramenta ou fabricar receita.
- B: modo de construção; 1–5: piso, parede, porta, baú e bancada; 6: desmontar; R: girar borda; clique: confirmar.
- F: interagir com porta, baú ou bancada próximos. Clique nas pilhas para transferir entre baú e mochila.
- Espaço: atacar o inimigo mais próximo dentro do alcance, com arma equipada ou punhos.
- G: abrir saque de inimigo derrotado próximo; clique nos itens para retirar.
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

Construção por células: pisos, paredes/portas nas bordas em duas orientações, baús de 12 slots e bancadas com receita de tábuas. Exige piso, distância e materiais; desmontar devolve metade dos custos (arredondada para baixo), e baús devem estar vazios. Execute também `lua tests/test_building.lua`.

Combate: zumbis e lobos com detecção, perseguição, retorno e ataques por alcance; punhos, machado, picareta e lança. Paredes e portas fechadas bloqueiam ataques e movimento. Inimigos derrotados deixam saque; tecido permite fabricar bandagens. IA usa desvio local, não navegação global. Arte e balanceamento provisórios. Execute também `lua tests/test_combat.lua`.

Salvamento, mapa mundial, gerenciamento de colonos, arte final e Android ficam para etapas posteriores. Coordenadas lógicas do mundo são independentes da projeção visual.

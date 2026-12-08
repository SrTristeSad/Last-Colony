# Last Colony — v0.0.5

Protótipo independente de sobrevivência e gerenciamento isométrico, em Lua e LÖVE 11.x. Código original. Arte externa Wild Camp é opcional, instalada localmente sob a licença do autor.

## Executar
Instale LÖVE 11.x (https://love2d.org/), clone o repositório e execute `love .` na raiz, ou arraste a pasta para o executável do LÖVE.

## Instalar a arte HD (Wild Camp)
1. Baixe gratuitamente **WildCamp_FREE.zip** na página oficial: https://dotplays.itch.io/wild-camp-hd-isometric-survival-tileset (opção gratuita).
2. Abra Last Colony no LÖVE 11.x.
3. Arraste o ZIP intacto para a janela do jogo. O indicador no topo deve mostrar "Arte HD: ativa". O ZIP é salvo na pasta local do jogo e recarregado nas próximas execuções.
4. Alternativamente, extraia o ZIP dentro de `assets/wildcamp/` (subpastas são detectadas automaticamente).

O pacote não está incluído neste repositório público. Licença: https://www.dotplays.com/game-assets/wild-camp/ . A versão gratuita não inclui todos os personagens, móveis ou ícones do projeto. O adaptador carrega terreno, recursos, decoração, bancada e ícones disponíveis; paredes e portas continuam com desenho próprio para respeitar a colisão nas bordas. Personagem com desenho em camadas, inimigos e móveis restantes ainda são provisórios. Sem pacote, o jogo usa terreno procedural texturizado e desenhos originais.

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
Mapa isométrico, câmera, colisões, profundidade, coleta, 16 slots com pilhas, fabricação, machado e picareta equipáveis, fome, sede, saúde, alimentos e água. As ferramentas aumentam o rendimento dos recursos correspondentes. A sobrevivência continua enquanto a mochila está aberta. Terreno texturizado, renderização de sprites HD quando instalados e animação provisória.

## Estrutura
- `data/`: catálogo de itens e receitas.
- `src/`: mundo, jogador, inventário, sobrevivência, projeção, renderização e interface.
- `tests/`: testes de lógica sem dependência do LÖVE.

Execute `lua tests/test_core.lua` na raiz para testar a lógica básica.

Construção por células: pisos, paredes/portas nas bordas em duas orientações, baús de 12 slots e bancadas com receita de tábuas. Exige piso, distância e materiais; desmontar devolve metade dos custos (arredondada para baixo), e baús devem estar vazios. Execute também `lua tests/test_building.lua`.

Combate: zumbis e lobos com detecção, perseguição, retorno e ataques por alcance; punhos, machado, picareta e lança. Paredes e portas fechadas bloqueiam ataques e movimento. Inimigos derrotados deixam saque; tecido permite fabricar bandagens. IA usa desvio local, não navegação global. Arte dos inimigos e balanceamento provisórios. Execute também `lua tests/test_combat.lua`.

Salvamento, mapa mundial, gerenciamento de colonos, arte final e Android ficam para etapas posteriores. Coordenadas lógicas do mundo são independentes da projeção visual.

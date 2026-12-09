# Last Colony 3D — arquitetura e estado

Decisão: OpenMW é o único motor de execução. Não usar mapas, cidades, personagens ou assets comerciais de Morrowind ou GTA III. Os outros repositórios são fontes de código, não motores executados paralelamente.

## Fontes fixadas
- OpenMW: 383d8a9ae3ada0558cc46d924500038ebc31517a (GPLv3, versão de desenvolvimento 0.53.0).
- 3DWorld: 52e0f68c0483123867bb3ff2e0fe9674048376ea (GPL-3.0 informado pelo GitHub).
- OpenRW: 5c5f266b71aa55aeec8cb4d823f19e7c4348f3bd (GPL-3.0 informado pelo GitHub).

O OpenMW está copiado diretamente em engine/openmw; os snapshots dos doadores estão em vendor/, com submódulos de referência opcionais em upstream/. As licenças e avisos originais permanecem junto ao código. Antes de copiar arquivos, verificar os cabeçalhos, dependências e licenças individuais, preservar avisos e fornecer o código-fonte correspondente ao distribuir binários. Assets externos exigem análise própria.

## Fronteiras de integração
1. OpenMW: renderização, RPG, física, navegação existente, Lua e editor OpenMW-CS. Criar um jogo independente (.omwgame e recursos próprios), com célula inicial e registros obrigatórios. Não carregar Morrowind.esm.
2. 3DWorld: estudar src/city_gen.cpp, src/roads.cpp, src/gen_buildings.cpp, src/building_floorplan.cpp, src/building_rooms.cpp, src/building_room_obj_place.cpp e src/building_geom.cpp. Extrair geração antes do desenho; produzir geometria, materiais, posições e metadados persistentes. Importar no OpenMW com colisão e navegação correspondentes. Não vincular o renderizador do 3DWorld.
3. OpenRW: estudar rwengine/src/ai/TrafficDirector.cpp, AIGraph.cpp e rwengine/src/objects/VehicleObject.cpp e seus testes. Adaptar o grafo de ruas gerado pelo 3DWorld, veículos e controle ao mundo e à física do OpenMW. Não carregar arquivos do GTA.
4. Last Colony: implementar inventário, crafting, sobrevivência e combate na nova base após o primeiro cenário independente funcionar. As regras do protótipo anterior podem ser consultadas na branch legacy-2d, sem dependência do executável LÖVE. Construção, destruição e zumbis são etapas posteriores, não componentes já integrados.

## Contrato espacial proposto (a validar)
Coordenadas canônicas em metros, eixo Z vertical, identificadores estáveis derivados da seed e da estrutura lógica. Conversão de escala, eixos e orientações exclusivamente nos adaptadores de cada motor. A geometria visual não está limitada a cubos. Estradas terão identificadores de nós e segmentos para alimentar o trânsito. Portas, janelas e móveis devem ser entidades individualmente identificáveis para persistência e destruição futura.

## Critérios do primeiro marco
- Compilar OpenMW fixado e OpenMW-CS.
- Abrir uma célula de jogo própria sem dados de Morrowind.
- Exibir e percorrer uma casa de teste com colisão.
- Só então importar uma rua e casas do 3DWorld; depois testar um veículo seguindo um trajeto.

## Estado
As fontes estão armazenadas no repositório. O leitor nativo já validou o primeiro cenário experimental; o núcleo cinemático de trânsito tem testes próprios. Há importadores parciais de geometria e uma integração visual experimental do trânsito no código do OpenMW. A compilação e a renderização da integração completa, a geração de uma cidade real e o personagem jogável ainda precisam ser validados. A main contém somente a base 3D e suas ferramentas; o protótipo 2.5D completo, incluindo seus testes, foi preservado na branch legacy-2d.

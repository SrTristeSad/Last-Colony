# Last Colony — RPG de sobrevivência 3D

Simulação urbana e RPG de sobrevivência em C++ e Lua. OpenMW é o único motor de execução. Adaptamos o 3DWorld para geração de cidades e casas, e o OpenRW para trânsito e veículos. Não usamos mapas ou assets comerciais de Morrowind ou GTA III.

## Código-fonte

```sh
git clone https://github.com/SrTristeSad/Last-Colony.git
cd Last-Colony
```

O motor OpenMW está diretamente em `engine/openmw/`. As fontes selecionadas dos doadores estão em `vendor/3DWorld/` e `vendor/OpenRW/`. Os submódulos em `upstream/` são referências opcionais para o trabalho de adaptação, não dependências de compilação da base.

## Compilar a base

Instale Python 3, CMake 3.28+, compilador C++20 e as dependências do [OpenMW](https://wiki.openmw.org/index.php?title=Development_Environment_Setup).

```sh
python tools/build-openmw.py --jobs 2
```

## Testes e conteúdo experimental

```sh
python tests/test_preview.py
python tests/test_3dworld_bridge.py
cmake -S native/traffic -B build/traffic
cmake --build build/traffic
ctest --test-dir build/traffic --output-on-failure
```

- [Arquitetura e migração](docs/3d-migration.md)
- [Cenário de teste original](docs/first-preview.md)
- [Conteúdo de inicialização independente (experimental)](docs/startup.md)
- [Integração 3DWorld](docs/3dworld-bridge.md)
- [Núcleo de trânsito e preview](docs/traffic-core.md)
- [Procedência das fontes](docs/source-import.md)

## Estado

A main contém apenas o desenvolvimento 3D. O leitor do OpenMW validou o primeiro cenário original, e existem testes do núcleo de trânsito. O primeiro teste gráfico integrado (run 48237832929) passou com movimento do personagem. Ainda não há pacote executável Windows nem validação completa das mecânicas. A cidade real e os veículos com física ainda precisam de implementação. Os módulos experimentais de sobrevivência reaproveitam código do BasicNeeds e Zara, com procedência e licenças em vendor/ e docs/startup.md.

O protótipo antigo em LÖVE/Lua permanece completo na [branch legacy-2d](https://github.com/SrTristeSad/Last-Colony/tree/legacy-2d), sem misturar sua execução ou testes com a main.

# Last Colony — migração 3D

RPG de sobrevivência e simulação urbana em C++ e Lua. OpenMW é o único motor de execução. O código de referência do 3DWorld fornece geração procedural de cidades/casas; OpenRW fornece trânsito e veículos. Nenhum mapa ou asset comercial de Morrowind ou GTA III será usado.

## Código-fonte
```sh
git clone https://github.com/SrTristeSad/Last-Colony.git
cd Last-Colony
```
A importação de fontes fixadas é feita pelo workflow [Import pinned 3D sources](https://github.com/SrTristeSad/Last-Colony/actions/workflows/vendor-sources.yml). Após sua conclusão, engine/openmw contém uma cópia direta do motor, e vendor/ contém fontes selecionadas dos doadores. Se ainda não importadas, execute `git submodule update --init --recursive engine/openmw` para compilar a referência do OpenMW, ou rode `bash tools/vendor-sources.sh` em um checkout limpo com submódulos não inicializados para preparar a importação local.

Os submódulos upstream/ permanecem como referências opcionais. Modelos, texturas, sons e binários dos doadores não são importados automaticamente. As cópias dos doadores não são motores integrados nem projetos completos para compilação.

## Compilar a base
Instale Python 3, CMake 3.28+, compilador C++20 e as dependências do [OpenMW](https://wiki.openmw.org/index.php?title=Development_Environment_Setup).

```sh
python tools/build-openmw.py --jobs 2
```

O script compila a base e o editor OpenMW-CS, não um Last Colony jogável. O conteúdo independente e os adaptadores ainda precisam ser implementados.

- [Arquitetura da migração](docs/3d-migration.md).
- [Protótipo 2.5D preservado](https://github.com/SrTristeSad/Last-Colony/tree/legacy-2d).
- [Procedência das fontes](docs/source-import.md).

Compilação e execução gráfica ainda não verificadas.

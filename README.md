# Last Colony — migração 3D

RPG de sobrevivência e simulação urbana em C++ e Lua. A nova base é OpenMW, com geração de cidades/casas adaptada de 3DWorld e trânsito/veículos adaptados de OpenRW. O jogo não utilizará mapas nem arquivos comerciais de Morrowind ou GTA III.

## Obter o código

```sh
git clone https://github.com/SrTristeSad/Last-Colony.git
cd Last-Colony
git submodule update --init --recursive engine/openmw
```

Para estudar os sistemas doadores:
```sh
git submodule update --init --recursive upstream/3DWorld upstream/openrw
```

## Compilar a base
Instale Python 3, CMake 3.28+ e compilador C++20. Instale também as dependências do OpenMW conforme o [guia oficial](https://wiki.openmw.org/index.php?title=Development_Environment_Setup), incluindo as necessárias ao editor OpenMW-CS.

```sh
python tools/build-openmw.py --jobs 2
```

O script configura OpenMW como projeto CMake independente, sem compilar os outros motores. Este comando compila a base e o editor, não um Last Colony 3D jogável. O conteúdo independente e os adaptadores ainda precisam ser implementados.

## Estado
- Fontes fixadas via submódulos Git.
- Arquitetura e marcos em [docs/3d-migration.md](docs/3d-migration.md).
- Protótipo original 2.5D v0.0.5 preservado na [branch legacy-2d](https://github.com/SrTristeSad/Last-Colony/tree/legacy-2d); seu README original permanece nessa branch.
- A compilação completa e a execução gráfica ainda não foram verificadas.

Licenças e avisos dos projetos externos devem ser preservados; assets comerciais não são distribuídos.

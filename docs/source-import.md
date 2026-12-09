# Importação de fontes
O script tools/vendor-sources.sh copia OpenMW completo (incluindo licenças) e seleciona código-fonte, shaders e documentação/licenças dos doadores, sem os assets e binários externos. O 3DWorld original contém recursos com créditos próprios, portanto não replicamos suas pastas de arte. OpenRW depende também de bibliotecas externas não incluídas na seleção. Esses snapshots são referências para adaptação, não builds autônomos dos doadores.

Versões:
- OpenMW 383d8a9ae3ada0558cc46d924500038ebc31517a
- 3DWorld 52e0f68c0483123867bb3ff2e0fe9674048376ea
- OpenRW 5c5f266b71aa55aeec8cb4d823f19e7c4348f3bd

O workflow precisa de permissão de escrita do GITHUB_TOKEN e de uma main sem proteção que impeça o push. Se falhar, consultar Actions; alternativa local: executar o script em checkout limpo, revisar o diff staged, commit e push. Não há force-push.

Manter avisos e verificar licenças individuais antes da integração e distribuição. O código copiado não significa que os sistemas estejam integrados.

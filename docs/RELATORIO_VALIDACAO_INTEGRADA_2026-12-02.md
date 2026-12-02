# Validação integrada da stack NSS — 2026-12-02

## Resultado

A integração de database, pipeline, Java e deployment foi exercitada em stack
Compose descartável, isolada por `COMPOSE_PROJECT_NAME=nss-deploy-audit-20261202`,
com portas próprias e credenciais sintéticas. Nenhum serviço ativo foi alterado.
Os dados SINAN e ESPORO foram publicados pelos fluxos oficiais; as consultas
Java e exportações foram reconciliadas com PostgreSQL.

A stack passou pelo `scripts/nss-deploy.sh up`, incluindo build das imagens,
provisionamento, migrations, contratos, healthchecks e smoke HTTP. Os dados
persistiram após recriação dos serviços. Após a atualização workflow-only do pin
do pipeline, o pré-voo do `up` passou para a release lock final; as etapas já
marcadas em checkpoint foram retomadas sem rebuild. O refresh oficial do catálogo
foi executado depois com a mesma release lock. O gate individual do pipeline e o artefato DTB fixado foram validados. Não houve
promoção em servidor.

## Releases examinadas

| Componente | Branch | Commit | Schema |
|---|---|---|---|
| NSS-database | `feat/national-coverage-validation` | `ce797a8d976f882ed8f54236e4d5554ad57ed5c2` | app `0010`, analytics `0005` |
| NSS-pipeline | `feat/national-coverage-validation` | `0b0853882847d333a8166d4812388bc6450b856e` | consome analytics `0005` |
| Java | `feat/national-coverage-validation` | `e5eabb67f556835490f767765b2834cdd7fe4b42` | lê schemas publicados |
| Deployment | `feat/national-coverage-validation` | `da0ee3b73fe0b9966b05e2d4ba73cd9079e4d9c8` | pins em `releases.yaml` |
| Frontend | `feat/national-coverage-validation` | `7de3eb7d2e727d0cdc9cd6390f701d4d79a4f0b4` | build técnico apenas |

O manifesto também fixa `ibge-dtb-2025`, ano 2025 e SHA-256
`d077a0e48c36cf18bcc96268b4a436200c014c6b8522c1a62d894acaf39dad27`.
Nenhuma referência flutuante foi introduzida. O pin antigo
`b3b49f6a3700d693d79eedf003eedb0517631c7f` está 13 commits atrás da branch
nacional e não contém o contrato analytics `0005`; portanto não é compatível com
este pipeline. A validação permaneceu em SHA imutável e os dois checkouts do CI
foram alinhados a `ce797a8...`, sem mudar para uma branch flutuante.

## Validação real SINAN humana — RAIV, 2023

Foi escolhido RAIV em 2023 após confirmar o arquivo PySUS de somente 8 linhas.
O CNES foi carregado apenas para os 7 municípios presentes nessa amostra. O
escopo de serving permaneceu municipal para esses 7 municípios; a tentativa de
servir cobertura Brasil foi corretamente recusada por cobertura CNES incompleta.

| Medida | Publicação observada |
|---|---:|
| Linhas recebidas | 8 |
| Linhas resolvidas/válidas | 8 |
| Descartadas | 0 |
| Grupos Gold / fatos | 8 / 8 |
| Casos agregados em PostgreSQL | 8 |
| Municípios mapeados / não mapeados | 8 / 0 |
| Lotes publicados | 2 |
| Soma após reexecução | 8 (sem duplicação) |

A API Java informou `AVAILABLE`, 8 mapeados e zero não mapeados; o endpoint
municipal retornou os 5571 municípios de referência, com soma de casos 8. Os
CSVs estaduais dos seis meses disponíveis totalizaram 162 linhas combinadas e
8 casos; as somas mensais coincidiram com o banco. Meses: janeiro, fevereiro,
maio, julho, setembro e novembro. Fingerprint da publicação:
`d538b45d3804a03533b3fbd813173676`.

A seleção é pequena e demonstra o fluxo real sem constituir carga nacional de
dados epidemiológicos. A importação do CNES ficou limitada aos 7 municípios;
não se executou CNES nacional.

## Validação real ESPORO

Foi usado o arquivo local `nss-pipeline/banco_sivs_esporo_animal_campos_23_09_26.xlsx`
(258 registros), sem novo download. Duas execuções do comando oficial
`python -m app.pipeline.esporo.run --path /source.xlsx --load` concluíram
Bronze, Silver, Gold e publicação PostgreSQL.

- Entrada e casos publicados: 258; mapeados: 258; territórios desconhecidos: 0.
- Agregações históricas Gold: 96; leitura vigente sem duplicação: soma 258.
- Faixa etária desconhecida: 183; anos disponíveis: 2025 e 2026.
- Fingerprint: `6ddef4a17efcad9419bf08fac9797479c504efc168589f03aaf017431ecf527e`.
- Java retornou cobertura `AVAILABLE`, elegíveis/mapeados 258, território
  ausente 0; resumo municipal e CSV somaram 258.

Os dados históricos ESPORO permaneceram separados das notificações clínicas
veterinárias. O banco clínico operacional estava vazio; o perfil oficial de
carga clínica foi executado e publicou snapshot vazio com sucesso. Os testes
sintéticos da pipeline cobrem dois lotes completos, lote vigente, concorrência
e rollback.

## Banco, serviços e deployment

O script oficial `scripts/nss-deploy.sh up` foi executado em projeto Compose
isolado, com PostgreSQL, Redis de aplicação, Redis de analytics, backend,
pipeline, frontend técnico e proxy. O teste do schema confirmou app `0010`,
analytics `0005`, contratos clínico/animal e permissões. PostgreSQL, Redis e
backend passaram healthchecks; proxy ficou disponível em `127.0.0.1:18080`.
Uma segunda execução foi idempotente e os dados publicados continuaram
consultáveis após recriação dos serviços.

A investigação da API animal revelou que `provision` criava roles, mas não
reaplicava grants de schema em bancos já migrados. `NSS-database` passou a
reconciliar grants ao provisionar roles e adicionou regressão em
`tests/schema-smoke.sh`. O schema smoke passou no container construído do SHA
final; `has_schema_privilege` confirmou `USAGE` e a API animal voltou a 200.

O perfil clínico vazio revelou que SQLAlchemy não aceitava a inserção de fatos
com uma lista vazia por falta do bind `source_dataset`. `NSS-pipeline` agora
omite a inserção de fatos quando não há linhas e ainda grava metadados do
snapshot vazio, com regressão de integração adicionada. O fluxo oficial em
deployment confirmou o caso; a regressão unitária nova aguarda execução CI.

O checkout do frontend estava sujo no workspace principal. Para não tocar nele,
o build técnico usou clone limpo no SHA fixado. Nenhuma auditoria funcional de
frontend foi realizada. O teste amplo `contract-test` não foi executado: seus
fixtures pressupõem agravos/anos ausentes no conjunto deliberadamente pequeno
RAIV 2023. A reconciliação foi feita com os endpoints e CSVs aplicáveis aos
dados publicados.

## GitHub Actions observados em 2026-12-02

- Java verification no SHA `e5eabb67...`: push run
  [46917102483](https://github.com/Zadoque/Site-Sala-de-Situa-o-de-Saude-Java/actions/runs/46917102483)
  e pull request run
  [46917122079](https://github.com/Zadoque/Site-Sala-de-Situa-o-de-Saude-Java/actions/runs/46917122079), ambos sucesso.
  Verify local: 515 testes, 0 falhas/erros/skips; JaCoCo linhas 90,33%,
  branches 75,80%, métodos 91,78%; PIT 92 mutantes, 84 mortos, 91%,
  test strength 100%; ArchUnit aprovado.
- Database no SHA final `ce797a8...`: run
  [46923615619](https://github.com/Zadoque/NSS-database/actions/runs/46923615619),
  sucesso.
- Pipeline no SHA `0b085388...`: workflow manual
  [46924786786](https://github.com/Zadoque/NSS-pipeline/actions/runs/46924786786)
  aprovado. Unitários: 776 aprovados, 36 selecionados fora do job, 1 warning.
  Integração: 36 aprovados, 776 selecionados fora do job, 1 warning. O job de
  Compose/preflight/build/observabilidade/migration/roles/backup/dashboards
  também passou. A execução anterior
  [46924268362](https://github.com/Zadoque/NSS-pipeline/actions/runs/46924268362)
  falhou antes do preflight porque faltava a variável sintética
  `VETERINARY_SOURCE_DATABASE_URL`; ela foi adicionada ao ambiente de CI e o
  run final passou. Ambos os checkouts de database do workflow foram fixados
  no commit imutável validado `ce797a8...`; também foi habilitado
  `workflow_dispatch`, sem alteração dos jobs. O PR #34 segue draft. O teste
  local da suíte completa (811 aprovados) precedeu a pequena correção de
  snapshot vazio; a tentativa local da regressão nova falhou antes da coleta
  porque o Python do ambiente não carregou `libstdc++.so.6`.

O PR #1 do database e o PR #34 do pipeline continuam draft. Nenhum foi marcado
pronto nem mergeado. O pin original de database `b3b49f6a3700d693d79eedf003eedb0517631c7f`
não satisfazia o contrato analytics `0005` esperado pelo pipeline; os jobs CI
agora usam o SHA imutável `ce797a8...`, que contém as migrations e a reconciliação
de grants e cujo gate do database passou.

## Catálogo IBGE fixado

A primeira tentativa do `DTB_2025.zip` retornou HTTP 503. A seguinte respondeu HTTP 200; 1.635.600 bytes foram baixados e o SHA-256 correspondeu ao manifesto (`d077a0e48c36cf18bcc96268b4a436200c014c6b8522c1a62d894acaf39dad27`). O item 8 do `nss-deploy.sh` promoveu esse artefato na stack descartável em 51 s. O item 7 confirmou catálogo ativo `ibge-dtb-2025`, ano 2025, status `VALIDATED`, com 5571 municípios. O refresh anterior pela API pública também havia validado catálogo nacional; não foi usado como substituto do DTB fixado.

## Tempos medidos e estimativa

Os tempos abaixo são durações observadas dos comandos/jobs, não uma estimativa
retroativa de horas de trabalho humano. Onde o log disponível não preservou a
duração individual, o tempo não é inventado.

| Etapa | Tempo observado |
|---|---:|
| Java Maven Verify local | 6 min 27 s |
| PIT | ~22 s |
| Pipeline suíte completa anterior à correção de snapshot vazio | 4 min 05 s |
| Schema smoke do database, incluindo build da imagem | ~22 s |
| Build inicial da imagem pipeline | ~55 s |
| Build incremental das imagens no último `up` | ~38 s |
| `nss-deploy.sh up`, pré-voo com manifesto final e estado já completado | ~8 s (etapas de build/serviços retomadas por checkpoint) |
| `nss-deploy.sh` item 8, promoção DTB 2025 fixado | 51 s |
| `nss-deploy.sh` item 7, confirmação de catálogo e CNES | 9 s |
| CI pipeline, jobs unit/integration/compose | 1 min 2 s / 2 min 7 s / 2 min |
| Primeiro CI pipeline, falha por variável sintética ausente | 17 s até bloqueio |
| CNES limitado a 7 municípios | ~67 s |
| Publicações RAIV repetidas | ~8 s |
| Duas publicações ESPORO | ~12 s |

O trabalho efetivamente concluído cobriu Java/CI, correções e CI do database,
correção do pipeline, integração e schemas, aquisição e carga real de baixo
volume, reconciliação API/CSV, execução do deployment isolado e registro dos
resultados. As durações acima são o tempo de máquina verificável; a atividade
manual e as esperas externas não têm telemetria horária confiável neste
ambiente, portanto não são apresentadas como horas consumidas exatas.

A janela inicial de **8–12 horas** foi recalculada após contabilizar os itens
concluídos. Desde o início deste goal decorreram **2 h 18 min de parede**,
incluindo filas de CI; isso não equivale a esforço focado. Os tempos de máquina
medidos acima são os registros objetivos por etapa. Não há telemetria de horas
humanas focadas por atividade, portanto não foram estimadas como consumo real.

Estimativa restante de esforço focado: **0,25–0,5 hora** para fechar o relatório, validar novamente os pins do manifesto e registrar os SHAs finais publicados. A promoção e o catálogo estão confirmados; não há espera externa pendente. Os gates Java, database e pipeline, integração de APIs, deployment descartável e documentação estão concluídos; não estão incluídos como trabalho restante. Não se repetirão testes aprovados sem mudança correspondente.

Esta estimativa não inclui auditoria funcional do frontend, alteração do
ambiente ativo, deployment em produção nem carga nacional de dados
epidemiológicos.

## Estado final

Nenhuma etapa técnica da validação transversal permanece pendente. Os containers do projeto isolado foram parados após a verificação; os volumes de dados foram preservados. A auditoria funcional do frontend continua reservada para sessão posterior, conforme o escopo.

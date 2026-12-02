# Validação integrada da stack NSS — 2026-12-02

## Resultado

A integração de database, pipeline, Java e deployment foi exercitada em stack
Compose descartável, isolada por `COMPOSE_PROJECT_NAME=nss-deploy-audit-20261202`,
com portas próprias e credenciais sintéticas. Nenhum serviço ativo foi alterado.
Os dados SINAN e ESPORO foram publicados pelos fluxos oficiais; as consultas
Java e exportações foram reconciliadas com PostgreSQL.

A stack passou pelo `scripts/nss-deploy.sh up`, incluindo build das imagens,
provisionamento, migrations, contratos, healthchecks e smoke HTTP. Os dados
persistiram após recriação dos serviços. O trabalho ainda não satisfaz todo o
gate de release: falta um run CI do pipeline no SHA atual, assim como a
validação do artefato DTB 2025 fixado, que estava indisponível durante esta
execução. Não houve promoção em servidor.

## Releases examinadas

| Componente | Branch | Commit | Schema |
|---|---|---|---|
| NSS-database | `feat/national-coverage-validation` | `ce797a8d976f882ed8f54236e4d5554ad57ed5c2` | app `0010`, analytics `0005` |
| NSS-pipeline | `feat/national-coverage-validation` | `6668e853c39643d74b2ec346499462238488856f` | consome analytics `0005` |
| Java | `feat/national-coverage-validation` | `e5eabb67f556835490f767765b2834cdd7fe4b42` | lê schemas publicados |
| Deployment | `feat/national-coverage-validation` | `da0ee3b73fe0b9966b05e2d4ba73cd9079e4d9c8` | pins em `releases.yaml` |
| Frontend | `feat/national-coverage-validation` | `7de3eb7d2e727d0cdc9cd6390f701d4d79a4f0b4` | build técnico apenas |

O manifesto também fixa `ibge-dtb-2025`, ano 2025 e SHA-256
`d077a0e48c36cf18bcc96268b4a436200c014c6b8522c1a62d894acaf39dad27`.
Nenhuma referência flutuante foi introduzida.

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
- Pipeline no SHA `6668e853...`: execução manual do workflow iniciada em
  [46924268362](https://github.com/Zadoque/NSS-pipeline/actions/runs/46924268362);
  estava `queued` no momento da redação e seu resultado deve ser registrado
  antes de declarar o gate aprovado. O workflow agora faz checkout do database
  no SHA final validado `ce797a8...` em ambos os jobs que constroem a imagem e
  permite `workflow_dispatch`; jobs e critérios não foram alterados. O PR #34
  segue draft. O teste local da suíte completa (811 aprovados) precedeu a
  pequena correção de snapshot vazio; a tentativa local da regressão nova
  falhou antes da coleta porque o Python do ambiente não carregou
  `libstdc++.so.6`.

O PR #1 do database e o PR #34 do pipeline continuam draft. Nenhum foi marcado
pronto nem mergeado.

## Catálogo IBGE fixado

O download do `DTB_2025.zip` no endpoint fixado falhou com HTTP 503, sem
promover arquivo parcial. O caminho alternativo FTP também não estava
acessível. Para permitir o teste isolado, foi executado o refresh oficial do
pipeline pela API pública de localidades do IBGE. O catálogo nacional foi
validado, SHA-256
`1e38c0826f219e4fab1cb151ac16b372a33a8e3e01f1418564c3dc23556d7bc8`.
Isso comprova o fallback oficial e o catálogo, mas não substitui a validação do
artefato DTB e checksum do manifesto. Repetir a aquisição fixada quando o
endpoint estiver disponível antes do deployment que dependa desse pacote.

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
| CNES limitado a 7 municípios | ~67 s |
| Publicações RAIV repetidas | ~8 s |
| Duas publicações ESPORO | ~12 s |

O trabalho efetivamente concluído cobriu Java/CI, correções e CI do database,
correção do pipeline, integração e schemas, aquisição e carga real de baixo
volume, reconciliação API/CSV, execução do deployment isolado e registro dos
resultados. As durações acima são o tempo de máquina verificável; a atividade
manual e as esperas externas não têm telemetria horária confiável neste
ambiente, portanto não são apresentadas como horas consumidas exatas.

Estimativa restante: **8–12 horas de trabalho**, composta por:

| Trabalho pendente | Estimativa |
|---|---:|
| Obter execução CI verde do pipeline no SHA final, investigar eventual falha e registrar evidência | 1–3 h |
| Repetir download/validação do DTB fixado e confirmar checksum/catalog promotion | 0,5–2 h, sujeito à disponibilidade IBGE |
| Fechar revisão e sincronização das versões publicadas; registrar aprovação dos gates individuais restantes | 1–2 h |
| Consolidar documentação/runbook de deployment e checagem dos quatro pins | 1–2 h |
| Reserva para falhas ambientais e repetição apenas de gates afetados | 1,5–3 h |
| **Total** | **5–12 h** |

O intervalo operacional comunicado como **8–12 h** usa a parte superior da
estimativa por depender do CI externo e da disponibilidade IBGE. O limite
inferior aritmético das tarefas conhecidas é 5 horas; não inclui o tempo
imprevisível de fila/indisponibilidade externa. Esta estimativa não inclui
auditoria funcional do frontend, alteração do ambiente ativo, deployment em
produção nem carregamento nacional de dados epidemiológicos.

## Pendências antes de declarar pronto

1. Aguardar e inspecionar o run de GitHub Actions #46924268362 no SHA `6668e85`.
2. Validar o asset DTB 2025 e seu checksum fixado quando o endpoint voltar.
3. Registrar a decisão sobre os PRs draft e sincronizar a release final após os
gates correspondentes.
4. Manter a validação funcional do frontend para sessão separada; nesta etapa
   houve somente build e inicialização técnica.

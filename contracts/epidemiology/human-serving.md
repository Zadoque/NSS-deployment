# Epidemiologia humana — API NSS v1

Status: documentação de domínio. A RFC NSS v1.7 é a autoridade funcional; o contrato HTTP consolidado está em [`../openapi-nss-v1.7.yaml`](../openapi-nss-v1.7.yaml).

## Consulta humana

As rotas e filtros normativos estão no OpenAPI contratual v1.7. Consultas humanas usam município/unidade de notificação conforme granularidade prevista para SINAN. A competência vem de `DT_NOTIFIC`; cobertura indisponível não equivale a zero. CHEFE_GERAL, ADMINISTRADOR, AGENTE_EPIDEMIOLOGICO, ANALISTA_DADOS e ESCRITOR_CHEFE têm acesso inerente aos mapas; os demais papéis dependem do grant `map.human.view` ativo e do escopo aplicável.

| Operação | Parâmetros principais | Resultado |
|---|---|---|
| `GET /api/v1/epidemiology/region` e `/state` | filtros opcionais do recorte | regiões ou estados |
| `GET /api/v1/epidemiology/municipalities` | filtros opcionais do recorte | municípios de notificação |
| `GET /api/v1/epidemiology/districts` e `/neighborhoods` | filtros opcionais, incluindo `municipalityCode` e `districtCode` | distritos ou bairros com estado de cobertura explícito |
| `GET /api/v1/epidemiology/metadata` | sem parâmetros | disponibilidade por doença e ano e fingerprint publicados |
| `GET /api/v1/epidemiology/export` | mesmos filtros da consulta, `geography` e header `If-Match` | CSV agregado com metadados |

Os filtros são `disease`, `year`, `month`, `sex`, `ageBand`, `municipalityCode`, `districtCode`, `ufCode` e `regionCode`. Para exportar, envie no `If-Match` o `publicationFingerprint` retornado pela consulta do mesmo recorte. Se a publicação tiver mudado, a API responde `409`; atualize a consulta antes de repetir a exportação.

O contrato não promete que todo ano civil esteja publicado. A disponibilidade deve ser lida nos metadados do snapshot; a solicitação desta validação é RAIV 2023–2026, com 2026 parcial conforme a fonte disponível. Isso é critério desta rodada, não regra permanente da API.

## Verificação integrada

`NSS_ENV_FILE=... ./scripts/nss-deploy.sh contract-test` valida autenticação e a forma das respostas humanas/animais do snapshot corrente. A validação de dados deve ainda reconciliar totais API/exportação com PostgreSQL por SQL e registrar os resultados; a existência do endpoint não comprova cobertura da série.
<!-- openapi-operationIds: GET_api_v1_diseases, GET_api_v1_epidemiology_districts, GET_api_v1_epidemiology_export, GET_api_v1_epidemiology_metadata, GET_api_v1_epidemiology_municipalities, GET_api_v1_epidemiology_neighborhoods, GET_api_v1_epidemiology_region, GET_api_v1_epidemiology_state -->

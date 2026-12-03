# Epidemiologia humana — API NSS v1

Status: documentação de domínio. A RFC NSS v1.7 é a autoridade funcional; o contrato HTTP consolidado está em [`../openapi-nss-v1.7.yaml`](../openapi-nss-v1.7.yaml).

## Consulta humana

As rotas e filtros normativos estão no OpenAPI contratual v1.7, que preserva a base herdada da RFC v1.6 e incorpora os ajustes v1.7. Consultas humanas usam município/unidade de notificação conforme granularidade prevista para SINAN. A competência vem de `DT_NOTIFIC`; cobertura indisponível não equivale a zero. A autorização deve respeitar `map.human.view` e as regras de escopo da RFC.

| Operação | Parâmetros principais | Resultado |
|---|---|---|
| `GET /api/v1/epidemiology/municipalities` | `disease`, `year`, `month`; filtros opcionais `sex`, `ageBand`, `uf`, `region` | municípios de notificação |
| `GET /api/v1/epidemiology/districts` | `disease`, `year`, `month`, `municipality` | distritos, com estado de cobertura explícito |
| `GET /api/v1/epidemiology/neighborhoods` | `disease`, `year`, `month`, `municipality`, `district` | bairros/localidades da unidade notificadora |
| `GET /api/v1/epidemiology/metadata` | `disease` e `year` opcionais | anos, meses, geografia e fingerprint publicados |
| `GET /api/v1/epidemiology/export` | filtros de consulta e `geography` | CSV agregado com metadados |

O contrato não promete que todo ano civil esteja publicado. A disponibilidade deve ser lida nos metadados do snapshot; a solicitação desta validação é RAIV 2023–2026, com 2026 parcial conforme a fonte disponível. Isso é critério desta rodada, não regra permanente da API.

## Verificação integrada

`NSS_ENV_FILE=... ./scripts/nss-deploy.sh contract-test` valida autenticação e a forma das respostas humanas/animais do snapshot corrente. A validação de dados deve ainda reconciliar totais API/exportação com PostgreSQL por SQL e registrar os resultados; a existência do endpoint não comprova cobertura da série.
<!-- openapi-operationIds: GET_api_v1_epidemiology_districts, GET_api_v1_epidemiology_export, GET_api_v1_epidemiology_metadata, GET_api_v1_epidemiology_municipalities, GET_api_v1_epidemiology_neighborhoods -->

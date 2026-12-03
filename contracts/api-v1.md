# API NSS v1 — contrato-alvo v1.7

Status: contrato-alvo. A RFC NSS v1.7 é a autoridade funcional do projeto; seu delta mantém a API/OpenAPI herdada da v1.6 sem mudança automática de rota.

## Fontes e versões

- RFC funcional/UX vigente: `RFC_NSS_v1_7_Sistema_Completo/RFC_NSS_v1_7_Completo.md`.
- OpenAPI do RFC preservado: [`openapi-nss-v1.6-rfc.yaml`](openapi-nss-v1.6-rfc.yaml).
- OpenAPI-alvo após a regra textual v1.7 sobre município de notificação: [`openapi-nss-v1.7-contract.yaml`](openapi-nss-v1.7-contract.yaml).
- OpenAPI Java: [`openapi-nss-v1.7-backend.yaml`](openapi-nss-v1.7-backend.yaml), inventário da implementação para comparar com o alvo.
- Versão da API HTTP continua `/api/v1`; `1.7` identifica o documento de release, não o namespace da API.

O delta v1.7 preserva o OpenAPI herdado quando não o contradiz. A regra textual mais específica da v1.7 prevalece: a ficha clínica distingue município de notificação do contexto de residência/exposição. Por isso, o contrato 1.7 acrescenta `notificationMunicipalityIbge` ao request clínico; a cópia v1.6 continua intacta. O YAML do backend é inventário, não oráculo.

## Consulta humana

As rotas e filtros normativos são os do OpenAPI RFC v1.6 preservado pela v1.7. Consultas humanas usam município/unidade de notificação conforme granularidade prevista para SINAN. A competência vem de `DT_NOTIFIC`; cobertura indisponível não equivale a zero. A autorização deve respeitar `map.human.view` e as regras de escopo da RFC.

| Operação | Parâmetros principais | Resultado |
|---|---|---|
| `GET /api/v1/epidemiology/municipalities` | `disease`, `year`, `month`; filtros opcionais `sex`, `ageBand`, `uf`, `region` | municípios de notificação |
| `GET /api/v1/epidemiology/districts` | `disease`, `year`, `month`, `municipality` | distritos, com estado de cobertura explícito |
| `GET /api/v1/epidemiology/neighborhoods` | `disease`, `year`, `month`, `municipality`, `district` | bairros/localidades da unidade notificadora |
| `GET /api/v1/epidemiology/metadata` | `disease` e `year` opcionais | anos, meses, geografia e fingerprint publicados |
| `GET /api/v1/epidemiology/export` | filtros de consulta e `geography` | CSV agregado com metadados |

O contrato não promete que todo ano civil esteja publicado. A disponibilidade deve ser lida nos metadados do snapshot; a solicitação desta validação é RAIV 2023–2026, com 2026 parcial conforme a fonte disponível. Isso é critério desta rodada, não regra permanente da API.

## Consulta animal e ESPORO

As fontes são consultadas separadamente. Não somar fonte histórica e clínica.

| Operação | Parâmetros | Escopo |
|---|---|---|
| `GET /api/v1/animal/epidemiology/summary` | `sourceDataset` obrigatório; `competence` e `speciesCode` opcionais | resumo da fonte explicitada |
| `GET /api/v1/animal/epidemiology/municipalities` | `sourceDataset` obrigatório; `competence` opcional | mapa por município de notificação |
| `GET /api/v1/animal/epidemiology/metadata` | `sourceDataset` obrigatório | fingerprint, anos e completude da fonte |
| `GET /api/v1/animal/epidemiology/export` | `sourceDataset` obrigatório; `competence` opcional | CSV com proveniência e cobertura |

O alvo define fonte histórica `ESPORO_HISTORICAL_GABRIEL` separada da Gold clínica `VET_WEB_VERIFIED`. As duas publicam somente município de notificação, usam `Data da Notificação` como competência e não derivam bairro/distrito por CNES. Idade ausente permanece no total como não informada. Bairro e distrito são dimensões indisponíveis, nunca buckets com zero.

As respostas-alvo incluem `sourceDataset`, fingerprint de publicação, base e nível geográfico e metadados de cobertura/qualidade. O detalhe normativo está no OpenAPI RFC; nenhuma falha de cobertura deve ser mascarada como consulta válida com total zero.

## Verificação integrada

`NSS_ENV_FILE=... ./scripts/nss-deploy.sh contract-test` valida autenticação e a forma das respostas humanas/animais do snapshot corrente. A validação de dados deve ainda reconciliar totais API/exportação com PostgreSQL por SQL e registrar os resultados; a existência do endpoint não comprova cobertura da série.

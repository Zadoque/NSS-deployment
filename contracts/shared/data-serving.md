# Dados publicados e serving

Status: regras da versão atual de `NSS-database` e da Pipeline, alinhadas à RFC NSS v1.7; não descrevem migrations históricas.

## Schema e versões

O deployment fixa as versões em `releases.yaml`. O baseline é `app 002` e `analytics 001`, aplicado pelos arquivos ordenados em `NSS-database/migrations`. O runner atualiza a versão do schema; não inferir versão pelo nome da imagem.

## SINAN humano

A Pipeline percorre Bronze → Silver → Gold → PostgreSQL. A unidade de publicação é agravo e ano, com lote identificado, contagens reconciliáveis e ponteiro corrente. `DT_NOTIFIC` define ano e mês de competência. Filtros e geografia seguem [`../epidemiology/human-serving.md`](../epidemiology/human-serving.md) e o [OpenAPI v1.7](../openapi-nss-v1.7.yaml).

A validação desta release cobre RAIV 2023–2026; 2026 é parcial se a fonte PySUS ainda não disponibilizou o calendário completo. A carga nacional depende do catálogo IBGE validado e de lote CNES `COMPLETED`; lote parcial não pode ser promovido como cobertura nacional.

## ESPORO

A execução histórica é independente da Gold veterinária clínica. A fonte versionada é `banco_sivs_esporo_animal_campos_23_09_26.xlsx`; o deployment executa `python -m app.pipeline.esporo.run --path /app/banco_sivs_esporo_animal_campos_23_09_26.xlsx --load`.

A publicação substitui atomicamente o snapshot de `ESPORO_HISTORICAL_GABRIEL`, preserva histórico de metadata e registra lote, timestamp, fingerprint, totais e qualidade. O grão é municipal e usa município de notificação. `Data da Notificação` define competência; idade ausente permanece como não informada; distrito e bairro são indisponíveis. Não inferir município por CEP/CNES nem somar com `VET_WEB_VERIFIED`.

## Reconciliação

Para cada fonte e lote, registrar contagens de entrada/válidos/rejeitados e Gold; cobertura, períodos disponíveis e limitações; `batch_id`/`publication_fingerprint`; totais SQL, API e exportação sob filtros iguais; e resultado de idempotência e contrato HTTP. Dado não carregado, cobertura desconhecida e total zero são estados distintos. Não criar linhas zero para dimensões indisponíveis.

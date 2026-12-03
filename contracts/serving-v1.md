# Contrato de dados publicados — NSS

Status: contrato da versão atual do `NSS-database` e da Pipeline; não descreve migrations históricas.

## Schema e versões

O deployment fixa as versões informadas em `releases.yaml`. O baseline atual é `app 002` e `analytics 001`, aplicado pelos arquivos ordenados em `NSS-database/migrations`. O schema version é atualizado pelo próprio runner de migrations; não inferir uma versão pelo nome da imagem.

## SINAN Serving

A Pipeline percorre Bronze → Silver → Gold → PostgreSQL. O serving humano preserva a unidade de publicação por agravo e ano, com lote identificado, contagens reconciliáveis e ponteiro de publicação corrente. `DT_NOTIFIC` define ano/mês de competência. Filtros e geografia da API seguem [`api-v1.md`](api-v1.md) e o OpenAPI da release.

O conjunto de RAIV a validar nesta release cobre os anos civis 2023, 2024, 2025 e 2026. O último ano é parcial quando a fonte PySUS ainda não disponibilizou o calendário completo. A carga nacional depende do catálogo IBGE validado e de lote CNES `COMPLETED`; lote parcial não pode ser promovido como cobertura nacional.

## ESPORO histórico

A execução histórica é independente da Gold veterinária clínica. A fonte versionada da Pipeline é `banco_sivs_esporo_animal_campos_23_09_26.xlsx`; sua execução pelo deployment usa `python -m app.pipeline.esporo.run --path /app/banco_sivs_esporo_animal_campos_23_09_26.xlsx --load`.

A publicação substitui atomicamente o snapshot de `ESPORO_HISTORICAL_GABRIEL`, preserva histórico de metadata e registra lote, timestamp, fingerprint, totais e qualidade. O grão publicado é municipal e usa o município de notificação. `Data da Notificação` define competência; valores ausentes de idade permanecem como não informados; distrito e bairro são indisponíveis. Não inferir município por CEP/CNES e não somar essa fonte a `VET_WEB_VERIFIED`.

## Reconciliação e aceite

Para cada fonte e lote, o relatório de validação registra:

- contagem de entrada, registros válidos/rejeitados e totais Gold;
- cobertura territorial, anos/meses disponíveis e limitações da fonte;
- `batch_id`/`publication_fingerprint` consultado;
- totais de SQL, API e exportação, comparados sob os mesmos filtros;
- resultado de reexecução idempotente e status do contrato HTTP.

Dados não carregados, cobertura desconhecida e total observado igual a zero são estados distintos. Não promover dado parcial como nacional nem criar linhas zero para dimensões indisponíveis.

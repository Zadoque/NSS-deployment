# Runbook - deployment NSS 1.0

Este runbook executa os gates G0-G9 definidos na documentação normativa.

## G0 - contratos

Confirme o índice `contracts/README.md`, os documentos do domínio aplicável e o OpenAPI contratual `contracts/openapi-nss-v1.7.yaml`. A RFC NSS v1.7 é o oráculo; o inventário Java em `contracts/comparison/` serve somente para comparação. Nenhuma LLM deve alterar silenciosamente os contratos para fazer o código passar.

## Preparar imagens

Nos clones dos respectivos repositórios, construa e identifique imagens com SHA/tag explícita:

```bash
docker build -t nss-java:<sha> ./java-repo
docker build -t nss-frontend:<sha> ./frontend-repo
docker build -t nss-pipeline:<sha> ./pipeline-repo
```

Atualize `.env` com as tags. Frontend deve produzir imagem HTTP que sirva build estático na porta 80. Java expõe internamente 8080. Pipeline não é serviço web.

## Preparar segredos

```bash
cp .env.example .env
chmod 600 .env
```

Substitua todos os `CHANGE_ME`. Gere `JWT_SECRET` forte. Não versione `.env`.

## Backup antes de migração

Se o banco já contiver estado relevante:

```bash
docker compose up -d db
docker compose exec -T db pg_dump -U "$POSTGRES_ADMIN_USER" -d "$POSTGRES_DB" -Fc > nss-before-v1.dump
```

Os arquivos Java ficam em volumes Docker persistentes: `cms_assets`,
`municipal_uploads` e `institutional_assets`. A imagem prepara os diretórios
com o usuário não-root `nss` antes do primeiro mount. Inclua os três volumes
nos backups regulares e teste a restauração junto com a restauração do banco.
Nunca use `docker compose down -v` para recriar serviços.

Antes de substituir um Java antigo, `nss-deploy.sh` copia os arquivos desses
diretórios que ainda estejam no filesystem do container para os novos volumes,
e só então conclui a recriação. Se a cópia falhar, o script para antes de
retomar o tráfego e preserva a cópia temporária para recuperação.

Faça backup sem criar/remover containers auxiliares, durante uma janela de
manutenção para impedir novas gravações pelos usuários:

```bash
mkdir -p backups
docker compose stop caddy
docker compose exec -T java tar -czf - -C /data cms-assets municipal-uploads institutional-assets > "backups/nss-files-$(date +%F-%H%M%S).tar.gz"
docker compose start caddy
```

Para restaurar, mantenha o Caddy parado durante a cópia e extraia o arquivo
como o próprio usuário `nss` do serviço Java:

```bash
docker compose stop caddy
docker compose exec -T java tar -xzf - -C /data < backups/nss-files-YYYY-MM-DD-HHMMSS.tar.gz
docker compose start caddy
```

Confirme os três diretórios e proprietários depois da restauração e da
recriação do serviço: `docker compose exec java ls -ld /data/{cms-assets,municipal-uploads,institutional-assets}`.

## G1/G2 - pipeline e PostgreSQL

```bash
docker compose up -d db
docker compose run --rm db-permissions
docker compose run --rm migrate
docker compose --profile jobs run --rm pipeline --disease DENG --year 2026
```

Aplique Alembic conforme a imagem atual antes da carga quando necessário. Não execute Toxoplasmose até o código/base estar validado.

Exija: Serving 1.0, publicação transacional, soma Gold=PostgreSQL e não-mapeados contabilizados.

Após a carga, confirme a publicação corrente e seus metadados:

```sql
SELECT disease_codigo, ano, count(*) AS municipios,
       min(source_extracted_timestamp), max(added_at)
FROM analytics.pipeline_current_publication
GROUP BY disease_codigo, ano;
```

As consultas Java devem relacionar `fato_casos` com essa tabela por `disease_codigo`, `ano`, `cd_mun` e `batch_id`. O frontend deve exibir o `source_extracted_timestamp` retornado pela API.

## G3/G4 - Java e autenticação

```bash
docker compose up -d java
```

O Java usa `APP_RUNTIME_*` para a aplicação, `APP_MIGRATOR_*` para Flyway e
`ANALYTICS_READER_*` para consultas. A pipeline usa `ANALYTICS_WRITER_*` e o
Alembic usa `ANALYTICS_MIGRATOR_*`; nenhuma dessas funções usa a role
administrativa do PostgreSQL.

Verifique Flyway, login, endpoint protegido, refresh rotacionado e logout. Confirme auto-registro bloqueado e ausência de CRUD irrestrito de usuários.

## G5 - Frontend

```bash
docker compose up -d frontend caddy
curl -I http://127.0.0.1:${NSS_HTTP_PORT:-8080}/
```

O frontend deve usar `/api/v1` na mesma origem, não `localhost:8080` hardcoded no navegador.

## Grafana e Prometheus

```bash
docker compose up -d prometheus pushgateway grafana
curl -fsS http://127.0.0.1:9090/-/ready
curl -fsS http://127.0.0.1:3000/api/health
```

Grafana fica em `127.0.0.1:3000` e usa o datasource provisionado do Prometheus. Prioridade: Bronze, Silver, Gold, PostgreSQL/reconciliação e o estado da tabela `pipeline_current_publication`.

## G6/G7 - servidor e acesso externo

```bash
docker compose ps
ss -lntup
```

Esperado: DB e Java sem porta pública; Caddy/Grafana em loopback; SSH key-only. Depois execute `runbooks/bootstrap-ngrok.md`.

## G8 - E2E

Smoke: `Home -> /mapa -> login -> dashboard -> consulta API real -> refresh -> logout -> /mapa protegido`.

## G9 - registro da release

Registrar SHAs/tags de frontend, Java, pipeline, deployment e NixOS; batch de dados; reconciliação Gold/PostgreSQL; resultado E2E; pendências epidemiológicas.

A NSS 1.0 não está pronta apenas porque containers estão `Up`.

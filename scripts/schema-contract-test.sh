#!/usr/bin/env bash
set -Eeuo pipefail

DEPLOY_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$DEPLOY_ROOT"
ENV_FILE="${NSS_ENV_FILE:-/etc/nss/deployment.env}"
[[ -r "$ENV_FILE" ]] || { printf 'arquivo de ambiente ausente: %s\n' "$ENV_FILE" >&2; exit 2; }
set -a
# shellcheck disable=SC1091
source "$ENV_FILE"
set +a

compose_args=(--env-file "$ENV_FILE")
if [[ -n "${COMPOSE_PROJECT_NAME:-}" ]]; then
  compose_args+=(--project-name "$COMPOSE_PROJECT_NAME")
fi
read -r app_required analytics_required < <(
  NSS_RELEASE_MANIFEST="${NSS_RELEASE_MANIFEST:-$DEPLOY_ROOT/releases.yaml}" \
    scripts/nss-release.sh schema-values
)

db_query() {
  local database="$1" query="$2"
  docker compose "${compose_args[@]}" exec -T db \
    psql -X -v ON_ERROR_STOP=1 -U "$POSTGRES_ADMIN_USER" -d "$database" -Atqc "$query"
}

app_version=$(db_query "$POSTGRES_APP_DB" "SELECT version FROM nss_schema.version WHERE component='app'")
analytics_version=$(db_query "$POSTGRES_DB" "SELECT version FROM nss_schema.version WHERE component='analytics'")
[[ "$app_version" == "$app_required" ]] || {
  printf 'schema app instalado %s; release exige %s\n' "$app_version" "$app_required" >&2
  exit 1
}
[[ "$analytics_version" == "$analytics_required" ]] || {
  printf 'schema analytics instalado %s; release exige %s\n' "$analytics_version" "$analytics_required" >&2
  exit 1
}

app_contract=$(docker compose "${compose_args[@]}" exec -T db \
  psql -X -v ON_ERROR_STOP=1 \
  -U "$POSTGRES_ADMIN_USER" -d "$POSTGRES_APP_DB" -Atqc \
  "SELECT to_regclass('veterinary.v_ingestion_eligible') IS NOT NULL AND has_database_privilege('$NSS_ANALYTICS_READER_USER',current_database(),'CONNECT') AND has_column_privilege('$NSS_ANALYTICS_READER_USER','veterinary.v_ingestion_eligible','source_record_id','SELECT') AND has_column_privilege('$NSS_ANALYTICS_READER_USER','veterinary.v_ingestion_eligible','disease_code','SELECT') AND has_column_privilege('$NSS_ANALYTICS_READER_USER','veterinary.v_ingestion_eligible','notification_municipality_ibge','SELECT') AND NOT has_column_privilege('$NSS_ANALYTICS_READER_USER','veterinary.v_ingestion_eligible','source_event_id','SELECT') AND NOT has_column_privilege('$NSS_ANALYTICS_READER_USER','veterinary.v_ingestion_eligible','clinic_id','SELECT') AND NOT has_column_privilege('$NSS_ANALYTICS_READER_USER','veterinary.v_ingestion_eligible','validated_at','SELECT') AND NOT EXISTS (SELECT FROM pg_attribute WHERE attrelid='veterinary.v_ingestion_eligible'::regclass AND attname IN ('municipality_ibge','neighborhood_id') AND NOT attisdropped) AND NOT has_table_privilege('$NSS_ANALYTICS_READER_USER','veterinary.v_ingestion_eligible','INSERT')")
[[ "$app_contract" == t ]] || { printf 'contrato de leitura clínica no schema app inválido\n' >&2; exit 1; }

analytics_contract=$(docker compose "${compose_args[@]}" exec -T db \
  psql -X -v ON_ERROR_STOP=1 -U "$POSTGRES_ADMIN_USER" \
  -d "$POSTGRES_DB" -Atqc \
  "SELECT to_regclass('analytics_animal.fato_clinical') IS NOT NULL AND to_regclass('analytics_animal.fato_esporo_historical') IS NOT NULL AND to_regclass('analytics_animal.pipeline_metadata_current') IS NOT NULL AND to_regclass('analytics_animal.pipeline_metadata_history') IS NOT NULL AND EXISTS (SELECT FROM information_schema.columns WHERE table_schema='analytics_animal' AND table_name='fato_clinical' AND column_name='batch_id') AND EXISTS (SELECT FROM information_schema.columns WHERE table_schema='analytics_animal' AND table_name='fato_esporo_historical' AND column_name='batch_id') AND has_table_privilege('$NSS_ANALYTICS_READER_USER','analytics_animal.fato_clinical','SELECT') AND has_table_privilege('$NSS_ANALYTICS_READER_USER','analytics_animal.fato_esporo_historical','SELECT') AND has_table_privilege('$NSS_ANALYTICS_READER_USER','analytics_animal.pipeline_metadata_current','SELECT') AND has_table_privilege('$NSS_ANALYTICS_WRITER_USER','analytics_animal.fato_clinical','INSERT') AND has_table_privilege('$NSS_ANALYTICS_WRITER_USER','analytics_animal.pipeline_metadata_current','UPDATE')")
[[ "$analytics_contract" == t ]] || { printf 'contrato analytics animal ou privilégios inválidos\n' >&2; exit 1; }

printf 'schema app=%s analytics=%s e contratos clínico/animal: OK\n' "$app_version" "$analytics_version"

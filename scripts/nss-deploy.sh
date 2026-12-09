#!/usr/bin/env bash
set -Eeuo pipefail

DEPLOY_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${DEPLOY_ROOT}"
STATE_FILE="${NSS_DEPLOY_STATE_FILE:-${DEPLOY_ROOT}/.nss-deploy-state}"
ENV_FILE="${NSS_ENV_FILE:-/etc/nss/secrets/nss-deployment.env}"
RELEASE_MANIFEST="${NSS_RELEASE_MANIFEST:-${DEPLOY_ROOT}/releases.yaml}"

REPO_DATABASE="${NSS_DATABASE_REPO:-${DEPLOY_ROOT}/../NSS-database}"
REPO_JAVA="${NSS_JAVA_REPO:-${DEPLOY_ROOT}/../Site-Sala-de-Situa-o-de-Saude-Java}"
REPO_FRONTEND="${NSS_FRONTEND_REPO:-${DEPLOY_ROOT}/../nss-front-end}"
REPO_PIPELINE="${NSS_PIPELINE_REPO:-${DEPLOY_ROOT}/../nss-pipeline}"

timestamp() { date '+%Y-%m-%d %H:%M:%S'; }
log() { printf '[%s] %s\n' "$(timestamp)" "$*"; }
die() { log "ERRO: $*" >&2; exit 1; }

state_has() { [[ -f "$STATE_FILE" ]] && grep -Fxq "$1" "$STATE_FILE"; }
state_mark() { mkdir -p "$(dirname "$STATE_FILE")"; grep -Fxq "$1" "$STATE_FILE" 2>/dev/null || printf '%s\n' "$1" >> "$STATE_FILE"; }
state_reset() { rm -f "$STATE_FILE"; log "Estado removido: $STATE_FILE"; }

purge_docker() {
  command -v docker >/dev/null || die 'docker não encontrado'
  read -r -p 'Isso apagará todos os containers, volumes, imagens e redes não utilizadas. Digite APAGAR TUDO: ' confirm
  [[ "$confirm" == 'APAGAR TUDO' ]] || { log 'Limpeza Docker cancelada; nada foi removido.'; return 0; }
  log 'INÍCIO: limpeza completa do Docker'
  docker system prune --all --volumes --force
  state_reset
  log 'CONCLUÍDO: limpeza completa do Docker'
}

erase_database() {
  command -v docker >/dev/null || die 'docker não encontrado'
  read -r -p 'Isso apagará o banco PostgreSQL deste projeto Compose. Digite APAGAR BANCO: ' confirm
  [[ "$confirm" == 'APAGAR BANCO' ]] || { log 'Apagamento do banco cancelado; nada foi removido.'; return 0; }
  log 'Parando os serviços do projeto Compose'
  docker compose down
  log 'Removendo o volume PostgreSQL do projeto nss-v1'
  docker volume rm nss-v1_pgdata
  state_reset
  log 'Banco PostgreSQL apagado; o próximo start_database criará um banco novo.'
}

require_repositories() {
  local missing=()
  for pair in "NSS-database:${REPO_DATABASE}" "Java:${REPO_JAVA}" "frontend:${REPO_FRONTEND}" "pipeline:${REPO_PIPELINE}"; do
    local name=${pair%%:*} path=${pair#*:}
    [[ -d "$path" ]] || missing+=("${name} em ${path}")
  done
  ((${#missing[@]} == 0)) || die "repositórios ausentes: ${missing[*]}. Defina NSS_*_REPO ou monte os diretórios esperados."
  log "Repositórios encontrados: database=${REPO_DATABASE}, java=${REPO_JAVA}, frontend=${REPO_FRONTEND}, pipeline=${REPO_PIPELINE}"
}

require_env() {
  [[ -f "$ENV_FILE" ]] || die "arquivo de ambiente não encontrado: ${ENV_FILE}. Para o deploy integrado, copie SOMENTE nss-deployment/.env.example para esse caminho, preencha-o fora do Git e proteja-o com chmod 600. Os .env.example dos demais repositórios são apenas para execução isolada."
  [[ -r "$ENV_FILE" ]] || die "arquivo de ambiente sem permissão de leitura: ${ENV_FILE}"
  if [[ "$(stat -c '%a' "$ENV_FILE" 2>/dev/null || true)" != "600" ]]; then
    log "AVISO: ${ENV_FILE} não está com modo 600; ajuste com: chmod 600 ${ENV_FILE}"
  fi
  set -a
  # shellcheck disable=SC1091
  source "$ENV_FILE"
  set +a
  export COMPOSE_ENV_FILES="$ENV_FILE"
  local missing=()
  for name in POSTGRES_DB POSTGRES_ADMIN_USER POSTGRES_ADMIN_PASSWORD \
    POSTGRES_APP_DB NSS_APP_RUNTIME_USER NSS_APP_RUNTIME_PASSWORD \
    NSS_APP_MIGRATOR_USER NSS_APP_MIGRATOR_PASSWORD \
    NSS_ANALYTICS_READER_USER NSS_ANALYTICS_READER_PASSWORD \
    NSS_ANALYTICS_WRITER_USER NSS_ANALYTICS_WRITER_PASSWORD \
    JWT_SECRET GRAFANA_ADMIN_PASSWORD URL_TOKEN_SENDER_SCHEME URL_TOKEN_SENDER; do
    [[ -n "${!name:-}" ]] || missing+=("${name}")
  done
  ((${#missing[@]} == 0)) || die "variáveis ausentes em ${ENV_FILE}: ${missing[*]}"
  local placeholders
  placeholders=$(grep -E '(^|=)(CHANGE_ME[^[:space:]]*|change-me-before-deploy|<[^>]+>)([[:space:]]*$|$)' "$ENV_FILE" || true)
  [[ -z "$placeholders" ]] || die "valores placeholder ainda existem em ${ENV_FILE}; substitua-os antes do deploy"
  [[ "$URL_TOKEN_SENDER_SCHEME" == https ]] || die 'URL_TOKEN_SENDER_SCHEME deve ser https no deployment integrado'
  [[ ! "$URL_TOKEN_SENDER" =~ ^(localhost|127\.0\.0\.1)(:|$) ]] || die 'URL_TOKEN_SENDER não pode apontar para localhost'
  if [[ "${NSS_IMAGE_MODE:-digest}" == digest ]]; then
    [[ "${NSS_OUTBOX_ENABLED:-false}" == true ]] || die 'NSS_OUTBOX_ENABLED deve ser true na release de produção'
    [[ "${MAIL_SMTP_AUTH:-false}" == true && "${MAIL_SMTP_STARTTLS:-false}" == true && "${MAIL_SMTP_STARTTLS_REQUIRED:-false}" == true ]] || die 'SMTP de produção deve exigir autenticação e STARTTLS'
    for name in NSS_OUTBOX_PAYLOAD_SECRET MAIL_HOST MAIL_PORT MAIL_USERNAME MAIL_PASSWORD MAIL_FROM; do
      [[ -n "${!name:-}" ]] || die "${name} é obrigatório na release de produção"
    done
  fi
  local jwt_decoded_bytes
  jwt_decoded_bytes=$(printf '%s' "$JWT_SECRET" | base64 --decode 2>/dev/null | wc -c) || \
    die 'JWT_SECRET deve ser Base64 válido; gere-o com: openssl rand -base64 64'
  ((jwt_decoded_bytes >= 32)) || \
    die 'JWT_SECRET decodificado deve conter pelo menos 32 bytes; gere-o com: openssl rand -base64 64'
}

progress_bar() {
  local label="$1" percent="$2" elapsed="$3" width=28 filled
  filled=$((width * percent / 100))
  printf '\r%-34s [' "$label"
  printf '%*s' "$filled" '' | tr ' ' '#'
  printf '%*s' "$((width - filled))" '' | tr ' ' '.'
  printf '] %3d%% (%ss)' "$percent" "$elapsed"
}

step() {
  local name="$1"; shift
  local started ended
  started=$(date +%s)
  log "INÍCIO: ${name}"
  local output_file pid elapsed
  output_file=$(mktemp "${TMPDIR:-/tmp}/nss-deploy-step.XXXXXX")
  "$@" </dev/null >"$output_file" 2>&1 &
  pid=$!
  while kill -0 "$pid" 2>/dev/null; do
    elapsed=$(( $(date +%s) - started ))
    progress_bar "$name" $((10 + (elapsed % 80))) "$elapsed"
    sleep 1
  done
  if wait "$pid"; then
    progress_bar "$name" 100 "$(( $(date +%s) - started ))"
    printf '\n'
    sed -n '1,120p' "$output_file"
    ended=$(date +%s)
    log "CONCLUÍDO: ${name} ($((ended - started))s)"
    rm -f "$output_file"
  else
    progress_bar "$name" 100 "$(( $(date +%s) - started ))"
    printf '\n'
    sed -n '1,200p' "$output_file" >&2
    ended=$(date +%s)
    log "FALHOU: ${name} ($((ended - started))s)"
    log 'Consulte a saída acima e execute a opção de diagnóstico antes de repetir.'
    rm -f "$output_file"
    return 1
  fi
}

check_prerequisites() {
  command -v docker >/dev/null || die 'docker não encontrado'
  docker compose version >/dev/null || die 'Docker Compose v2 não encontrado'
  require_env
  docker compose --env-file "$ENV_FILE" config --quiet
  require_repositories
  NSS_RELEASE_MANIFEST="$RELEASE_MANIFEST" scripts/nss-release.sh validate >/dev/null
  NSS_RELEASE_MANIFEST="$RELEASE_MANIFEST" scripts/nss-release.sh check-worktrees >/dev/null
  log 'Compose válido; imagens e variáveis obrigatórias estão presentes.'
}

preflight_menu() {
  cat <<EOF

NSS deployment — pré-voo obrigatório
  1) Validar Docker Compose instalado
  2) Validar caminhos dos repositórios
  3) Validar arquivo de ambiente completo
  4) Validar configuração efetiva do Compose
  5) Validar pins de release e worktrees limpas
  6) Continuar para build e bootstrap

Arquivo de ambiente esperado: ${ENV_FILE}
EOF
  step '1/5 Docker Compose' bash -c 'command -v docker >/dev/null && docker compose version >/dev/null'
  step '2/5 repositórios' require_repositories
  step '3/5 arquivo de ambiente' require_env
  step '4/5 configuração Compose' docker compose --env-file "$ENV_FILE" config --quiet
  step '5/5 release e worktrees' bash -c 'NSS_RELEASE_MANIFEST="$1" scripts/nss-release.sh validate >/dev/null && NSS_RELEASE_MANIFEST="$1" scripts/nss-release.sh check-worktrees >/dev/null' _ "$RELEASE_MANIFEST"
  if [[ "${NSS_NONINTERACTIVE:-0}" == 1 ]]; then
    log 'Pré-voo concluído; prosseguindo em modo não interativo.'
  else
    read -r -p 'Pré-voo concluído. Continuar? [S/n] ' answer
    [[ -z "$answer" || "$answer" =~ ^[Ss]$ ]] || die 'bootstrap cancelado pelo operador'
  fi
}

build_images() {
  case "${NSS_IMAGE_MODE:-local-build}" in
    local-build)
      [[ "${NSS_PIPELINE_IMAGE_MODE:-local-build}" == local-build ]] ||
        die 'NSS_PIPELINE_IMAGE_MODE deve ser local-build quando NSS_IMAGE_MODE=local-build'
      step 'imagem do banco central' docker build -t "${NSS_DATABASE_IMAGE:-nss-database:003}" "$REPO_DATABASE"
      step 'imagem Java' docker build -t "${NSS_JAVA_IMAGE:-nss-java:local}" "$REPO_JAVA"
      step 'imagem frontend' docker build --build-arg VITE_USE_MOCKS=false --build-arg VITE_API_BASE_URL= -t "${NSS_FRONTEND_IMAGE:-nss-frontend:local}" "$REPO_FRONTEND"
      step 'imagem pipeline' docker build -t "${NSS_PIPELINE_IMAGE:-nss-pipeline:local}" "$REPO_PIPELINE"
      ;;
    digest)
      local image_name image_reference
      for image_name in NSS_DATABASE_IMAGE NSS_JAVA_IMAGE NSS_FRONTEND_IMAGE NSS_PIPELINE_IMAGE; do
        image_reference="${!image_name:-}"
        [[ "$image_reference" =~ @sha256:[[:xdigit:]]{64}$ ]] ||
          die "${image_name} deve ser um digest OCI SHA-256 no modo digest"
        log "SKIP ${image_name}: usando digest ${image_reference}"
      done
      ;;
    *)
      die 'NSS_PIPELINE_IMAGE_MODE deve ser digest ou local-build'
      ;;
  esac
}

start_database() {
  step 'PostgreSQL' docker compose up -d db
  step 'aguardar PostgreSQL' bash -c '
    for i in {1..60}; do
      if docker compose exec -T db pg_isready -U "${POSTGRES_ADMIN_USER}" -d "${POSTGRES_DB}" >/dev/null 2>&1; then
        printf "PostgreSQL pronto após %ss\\n" "$(( (i - 1) * 2 ))"
        exit 0
      fi
      sleep 2
    done
    docker compose logs --tail=100 db
    exit 1
  '
  step 'roles PostgreSQL' docker compose run --rm db-permissions
  step 'auditar roles PostgreSQL' docker compose exec -T db psql -U "${POSTGRES_ADMIN_USER}" -d "${POSTGRES_DB}" -v ON_ERROR_STOP=1 -c "SELECT rolname FROM pg_roles WHERE rolname IN ('${NSS_APP_RUNTIME_USER}','${NSS_APP_MIGRATOR_USER}','${NSS_ANALYTICS_READER_USER}','${NSS_ANALYTICS_WRITER_USER}') ORDER BY rolname;"
}

migrate_legacy_java_assets() {
  local previous staging pair name destination mounted contents java_container caddy_container copy_error
  local -a staged_names=()
  previous=$(docker compose ps -aq java | tail -n 1)
  [[ -n "$previous" ]] || { log 'Sem container Java anterior; volumes de arquivos serão inicializados vazios.'; return 0; }
  staging=$(mktemp -d "${TMPDIR:-/tmp}/nss-java-assets.XXXXXX")
  for pair in 'cms-assets:/data/cms-assets' 'municipal-uploads:/data/municipal-uploads' 'institutional-assets:/data/institutional-assets'; do
    name=${pair%%:*}; destination=${pair#*:}
    mounted=$(docker inspect --format "{{range .Mounts}}{{if eq .Destination \"${destination}\"}}yes{{end}}{{end}}" "$previous")
    [[ "$mounted" == yes ]] && continue
    mkdir -p "$staging/$name"
    if ! copy_error=$(docker cp "$previous:$destination/." "$staging/$name/" 2>&1); then
      if [[ "$copy_error" == *"Could not find the file"* ]]; then rmdir "$staging/$name"; continue; fi
      printf '%s\n' "$copy_error" >&2
      log "Não foi possível ler ${destination}; arquivos originais preservados no container ${previous}."
      return 1
    fi
    contents=$(find "$staging/$name" -mindepth 1 -print -quit)
    if [[ -n "$contents" ]]; then staged_names+=("$name"); else rmdir "$staging/$name"; fi
  done
  if ((${#staged_names[@]} == 0)); then
    rmdir "$staging"
    log 'Container Java anterior sem arquivos legados fora de volumes persistentes.'
    return 0
  fi

  log "Migrando arquivos Java existentes antes da recriação: ${staged_names[*]}"
  caddy_container=$(docker compose ps -q caddy)
  [[ -z "$caddy_container" ]] || docker compose stop caddy
  docker compose stop java
  if ! docker compose up -d java; then
    [[ -z "$caddy_container" ]] || docker compose start caddy || true
    log "Migração preservada em ${staging}; corrija o serviço e retome sem apagar esse diretório."
    return 1
  fi
  java_container=$(docker compose ps -q java)
  for name in "${staged_names[@]}"; do
    case "$name" in
      cms-assets) destination=/data/cms-assets ;;
      municipal-uploads) destination=/data/municipal-uploads ;;
      institutional-assets) destination=/data/institutional-assets ;;
    esac
    docker cp "$staging/$name/." "$java_container:$destination/"
    docker exec --user 0 "$java_container" chown -R nss:nss "$destination"
    docker exec "$java_container" test -w "$destination"
  done
  [[ -z "$caddy_container" ]] || docker compose start caddy
  rm -rf "$staging"
  log 'Arquivos existentes preservados nos volumes persistentes com permissões do usuário nss.'
}

start_java() {
  step 'Redis persistente' docker compose up -d redis redis-rate-limit redis-analytics
  step 'health Redis' docker compose exec -T redis redis-cli ping
  step 'health Redis de limites' docker compose exec -T redis-rate-limit redis-cli ping
  step 'health Redis de analytics' docker compose exec -T redis-analytics redis-cli ping
  step 'schema central NSS' docker compose run --rm migrate
  step 'contrato entre consumers e schema NSS' env NSS_ENV_FILE="$ENV_FILE" NSS_RELEASE_MANIFEST="$RELEASE_MANIFEST" scripts/schema-contract-test.sh
  migrate_legacy_java_assets
  step 'Java'  docker compose up -d java
  step 'health Java' bash -c '
    container=$(docker compose ps -q java)
    [[ -n "$container" ]] || { docker compose logs --tail=100 java; return 1; }
    for i in {1..30}; do
      status=$(docker inspect --format "{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}" "$container")
      [[ "$status" == healthy || "$status" == running ]] && exit 0
      sleep 2
    done
    docker compose logs --tail=100 java
    exit 1
  '
}

bootstrap_tty() {
  log 'Bootstrap completo em modo TTY'
  preflight_menu; state_mark prerequisites
  if ! state_has images; then build_images; state_mark images; else log 'SKIP images: estado concluído'; fi
  if ! state_has database; then start_database; state_mark database; else log 'SKIP database: estado concluído'; fi
  if ! state_has java; then start_java; state_mark java; else log 'SKIP java: estado concluído'; fi
  if ! state_has pipeline-preflight; then pipeline_preflight; state_mark pipeline-preflight; else log 'SKIP pipeline-preflight: estado concluído'; fi
  if ! state_has web; then start_web; state_mark web; else log 'SKIP web: estado concluído'; fi
  status
}

catalog_status() {
  step 'catálogo IBGE ativo' docker compose --profile jobs run --rm --entrypoint python pipeline -c \
    'from pathlib import Path; from app.pipeline.reference.ibge.storage import load_active_catalog; c=load_active_catalog(Path("/data/reference/ibge")); print({"catalog_id":c.metadata.catalog_id,"year":c.metadata.reference_year,"status":c.metadata.validation_status,"municipalities":len(c.municipalities())})'
  step 'lotes CNES' docker compose --profile jobs run --rm --entrypoint python pipeline -c \
    'from pathlib import Path; import json; root=Path("/data/silver/cnes"); print([{ "batch_id":p.parent.name.removeprefix("batch_id="), **json.loads((p.parent/"metadata.json").read_text())} for p in root.glob("batch_id=*/data.parquet")])'
}

refresh_ibge() {
  local catalog_id reference_year dtb_url expected_sha ibge_values
  ibge_values=$(NSS_RELEASE_MANIFEST="$RELEASE_MANIFEST" scripts/nss-release.sh ibge-values) ||
    die "não foi possível ler a configuração IBGE do manifesto: ${RELEASE_MANIFEST}"
  IFS=$'\t' read -r catalog_id reference_year dtb_url expected_sha <<<"$ibge_values"
  [[ -n "$catalog_id" && -n "$reference_year" && -n "$dtb_url" && -n "$expected_sha" ]] ||
    die 'manifesto IBGE incompleto'
  log "IBGE selecionado pelo manifesto: ${catalog_id}, ano ${reference_year}"
  if [[ "${NSS_NONINTERACTIVE:-0}" == 1 ]]; then
    log 'Confirmação interativa desabilitada; prosseguindo com o manifesto.'
  else
    read -r -p 'Baixar e ativar este catálogo IBGE? [digite SIM]: ' confirm
    [[ "$confirm" == SIM ]] || die 'atualização IBGE cancelada pelo operador'
  fi
  local args=(--root /data/reference/ibge --catalog-id "$catalog_id" --reference-year "$reference_year" --dtb-url "$dtb_url")
  args+=(--expected-sha256 "$expected_sha")
  step "atualizar catálogo IBGE ${catalog_id}" docker compose --profile jobs run --rm --entrypoint python pipeline \
    -m app.pipeline.reference.ibge.refresh "${args[@]}"
}

cnes_status() {
  step 'verificar carga CNES' docker compose --profile jobs run --rm --entrypoint python pipeline -c \
    'from pathlib import Path; import json; root=Path("/data/silver/cnes"); items=[]
for p in sorted(root.glob("batch_id=*/metadata.json")):
    data=json.loads(p.read_text()); items.append({"batch_id":p.parent.name.removeprefix("batch_id="),"status":data.get("status"),"rows":data.get("rows"),"municipalities":data.get("municipalities")})
print(json.dumps(items,ensure_ascii=False,indent=2))'
}

sinan_disease_menu() {
  local disease_lines number code label
  local -a disease_codes
  disease_lines=$(docker compose --profile jobs run --rm --no-deps --entrypoint python pipeline -c \
    'from app.pipeline.load import DISEASE_NAMES
for number, (code, label) in enumerate(DISEASE_NAMES.items(), 1):
    print(f"{number}\t{code}\t{label}")' < /dev/null) ||
    die 'não foi possível carregar a lista de doenças da imagem da pipeline'

  printf '\nDoenças SINAN disponíveis:\n' >&2
  while IFS=$'\t' read -r number code label; do
    [[ -n "$number" && -n "$code" ]] || continue
    disease_codes[number]="$code"
    printf '  %2s: %s — %s\n' "$number" "$code" "$label" >&2
  done <<<"$disease_lines"
  ((${#disease_codes[@]} == 49)) || die "a imagem retornou ${#disease_codes[@]} doenças; eram esperadas 49"

  local selection normalized diseases=''
  local -a selections
  if [[ -n "${NSS_SINAN_DISEASES:-}" ]]; then
    normalized="$NSS_SINAN_DISEASES"
    log "Doenças recebidas por NSS_SINAN_DISEASES: ${normalized}"
  else
    read -r -p 'Escolha os números separados por vírgula (ex.: 1,2): ' normalized
  fi
  [[ -n "$normalized" ]] || die 'selecione ao menos uma doença'
  IFS=',' read -r -a selections <<<"$normalized"
  local -A selected=()
  for selection in "${selections[@]}"; do
    selection="${selection//[[:space:]]/}"
    [[ "$selection" =~ ^[0-9]+$ ]] || die "seleção inválida: ${selection}"
    ((selection >= 1 && selection <= 49)) || die "número de doença fora do intervalo: ${selection}"
    if [[ -z "${selected[$selection]:-}" ]]; then
      selected[$selection]=1
      if [[ -n "$diseases" ]]; then diseases+=','; fi
      diseases+="${disease_codes[$selection]}"
    fi
  done
  printf 'Doenças selecionadas: %s\n' "$diseases" >&2
  printf '%s\n' "$diseases"
}

latest_completed_cnes_batch() {
  docker compose --profile jobs run --rm --no-deps --entrypoint python pipeline -c \
    'from pathlib import Path
import json
root = Path("/data/silver/cnes")
items = []
for metadata in root.glob("batch_id=*/metadata.json"):
    data = json.loads(metadata.read_text(encoding="utf-8"))
    if data.get("status") == "COMPLETED":
        items.append((data.get("batch_id", metadata.parent.name.removeprefix("batch_id=")), metadata))
print(sorted(items, reverse=True)[0][0] if items else "")' < /dev/null 2>/dev/null || true
}

update_sinan() {
  local diseases years cnes_batch disease_selection latest_cnes
  disease_selection=$(sinan_disease_menu | tail -n 1)
  diseases="$disease_selection"
  read -r -p 'Anos separados por vírgula [2024]: ' years; years=${years:-2024}
  latest_cnes=$(latest_completed_cnes_batch)
  if [[ -n "${NSS_CNES_BATCH_ID:-}" ]]; then
    cnes_batch="$NSS_CNES_BATCH_ID"
    log "Batch CNES recebido por NSS_CNES_BATCH_ID: ${cnes_batch}"
  elif [[ -n "$latest_cnes" ]]; then
    read -r -p "Batch CNES COMPLETED [${latest_cnes}]: " cnes_batch
    cnes_batch=${cnes_batch:-$latest_cnes}
  else
    read -r -p 'Batch CNES COMPLETED (obrigatório): ' cnes_batch
  fi
  [[ -n "$cnes_batch" ]] || die 'batch CNES COMPLETED é obrigatório para atualização nacional SINAN'
  log "SINAN selecionado: doenças=${diseases}, anos=${years}"
  if [[ "${NSS_NONINTERACTIVE:-0}" == 1 ]]; then
    log 'Confirmação interativa desabilitada; prosseguindo com a seleção informada.'
  else
    read -r -p 'Executar atualização SINAN com esta seleção? [digite SIM]: ' confirm
    [[ "$confirm" == SIM ]] || die 'atualização SINAN cancelada pelo operador'
  fi
  local args=(--diseases "$diseases" --years "$years" --catalog-root /data/reference/ibge --all-brazil --continue-on-error --allow-unavailable)
  [[ -n "$cnes_batch" ]] && args+=(--cnes-batch-id "$cnes_batch")
  run_sinan_with_progress "$diseases" "$years" "$cnes_batch" "${args[@]}"
}

run_sinan_with_progress() {
  local diseases="$1" years="$2" cnes_batch="$3"
  shift 3
  local output_file pid started snapshot total completed failed status percent remaining
  local recent current_item current_batch current_stage first_render=1
  output_file=$(mktemp "${TMPDIR:-/tmp}/nss-sinan.XXXXXX")
  started=$(date +%s)
  log "INÍCIO: atualização SINAN (${diseases}/${years})"
  docker compose --profile jobs run --rm --entrypoint python pipeline \
    -m app.pipeline.update_sinan "$@" </dev/null >"$output_file" 2>&1 &
  pid=$!
  trap 'kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; rm -f "$output_file"; exit 130' INT TERM
  while kill -0 "$pid" 2>/dev/null; do
    snapshot=$(docker compose --profile jobs run --rm --no-deps \
      -e NSS_MONITOR_DISEASES="$diseases" \
      -e NSS_MONITOR_YEARS="$years" \
      -e NSS_MONITOR_STARTED="$started" \
      --entrypoint python pipeline -c \
      'from pathlib import Path
import json, os
diseases = [value for value in os.environ["NSS_MONITOR_DISEASES"].split(",") if value]
years = sorted({value.strip() for value in os.environ["NSS_MONITOR_YEARS"].split(",") if value.strip()})
keys = {f"{disease}:{year}" for disease in diseases for year in years}
path = Path("/data/source/sinan/manifest.json")
manifest = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
started = float(os.environ["NSS_MONITOR_STARTED"])
entries = [manifest.get(key, {}) for key in keys]
def current(entry):
    value = entry.get("updatedAt") or entry.get("checkedAt")
    try:
        return value is not None and __import__("datetime").datetime.fromisoformat(value).timestamp() >= started
    except (TypeError, ValueError):
        return False
finished = [entry.get("status") if current(entry) else None for entry in entries]
done = sum(status in {"UPDATED", "UNCHANGED", "UNAVAILABLE", "FAILED"} for status in finished)
failed = sum(status in {"FAILED", "UNAVAILABLE"} for status in finished)
print(f"{len(keys)}\t{done}\t{failed}\t{done == len(keys)}")' \
      </dev/null 2>/dev/null || true)
    IFS=$'\t' read -r total completed failed status <<<"$snapshot"
    total=${total:-0}; completed=${completed:-0}; failed=${failed:-0}
    recent=$(tail -n 100 "$output_file" 2>/dev/null || true)
    current_item=$(printf '%s\n' "$recent" | sed -n 's/.*Verificando SINAN disease=\([^ ]*\) year=\([^ ]*\).*/\1\/\2/p' | tail -n 1)
    current_batch=$(printf '%s\n' "$recent" | sed -n 's|.*batch_id=\([^/]*/\)data.parquet.*|\1|p' | tr -d '/' | tail -n 1)
    current_stage=$(printf '%s\n' "$recent" | awk '
/Verificando SINAN/ { stage="fonte" }
/Bronze concluída/ { stage="Bronze" }
/Silver concluída/ { stage="Silver" }
/Iniciando carga SINAN/ { stage="Gold" }
END { print stage }')
    current_item=${current_item:-preparando}
    current_batch=${current_batch:-aguardando}
    current_stage=${current_stage:-preparando}
    if ((total > 0)); then
      percent=$((100 * completed / total))
      ((percent > 100)) && percent=100
      remaining=$((100 - percent))
      if [[ -t 1 ]]; then
        ((first_render == 0)) && printf '\033[1A'
        printf '\033[2K\r'
        progress_bar 'SINAN' "$percent" "$(( $(date +%s) - started ))"
        printf ' (%s/%s processados; faltam %s%%; %s falhas)\n' "$completed" "$total" "$remaining" "$failed"
        printf '\033[2K\r  atual: %s | etapa: %s | lote SINAN: %s | lote CNES: %s' \
          "$current_item" "$current_stage" "$current_batch" "$cnes_batch"
      else
        progress_bar 'SINAN' "$percent" "$(( $(date +%s) - started ))"
        printf ' (%s/%s processados; faltam %s%%; %s falhas)\n' "$completed" "$total" "$remaining" "$failed"
        printf '  atual: %s | etapa: %s | lote SINAN: %s | lote CNES: %s\n' \
          "$current_item" "$current_stage" "$current_batch" "$cnes_batch"
      fi
    else
      progress_bar 'SINAN' 0 "$(( $(date +%s) - started ))"
      printf ' (aguardando manifesto)\n'
      printf '  atual: %s | etapa: %s | lote SINAN: %s | lote CNES: %s\n' \
        "$current_item" "$current_stage" "$current_batch" "$cnes_batch"
    fi
    first_render=0
    sleep 5
  done
  trap - INT TERM
  if wait "$pid"; then
    [[ -t 1 ]] && printf '\n'
    progress_bar 'SINAN' 100 "$(( $(date +%s) - started ))"
    printf '\n'
    sed -n '1,160p' "$output_file"
    log "CONCLUÍDO: atualização SINAN ($(( $(date +%s) - started ))s)"
    rm -f "$output_file"
  else
    progress_bar 'SINAN' 100 "$(( $(date +%s) - started ))"
    printf '\n'
    sed -n '1,200p' "$output_file" >&2
    log "FALHOU: atualização SINAN ($(( $(date +%s) - started ))s)"
    rm -f "$output_file"
    return 1
  fi
}

parquet_status() {
  step 'verificar manifestos Parquet SINAN' docker compose --profile jobs run --rm --entrypoint python pipeline -c \
    'from pathlib import Path; import json; p=Path("/data/source/sinan/manifest.json"); print(json.dumps(json.loads(p.read_text()) if p.exists() else {"status":"missing","path":str(p)},ensure_ascii=False,indent=2))'
}

run_serving_load() {
  local diseases years cnes_batch disease_selection latest_cnes
  disease_selection=$(sinan_disease_menu | tail -n 1)
  diseases="$disease_selection"
  read -r -p 'Anos separados por vírgula [2024]: ' years; years=${years:-2024}
  latest_cnes=$(latest_completed_cnes_batch)
  if [[ -n "${NSS_CNES_BATCH_ID:-}" ]]; then
    cnes_batch="$NSS_CNES_BATCH_ID"
    log "Batch CNES recebido por NSS_CNES_BATCH_ID: ${cnes_batch}"
  elif [[ -n "$latest_cnes" ]]; then
    read -r -p "Batch CNES COMPLETED [${latest_cnes}]: " cnes_batch
    cnes_batch=${cnes_batch:-$latest_cnes}
  else
    read -r -p 'Batch CNES COMPLETED (obrigatório): ' cnes_batch
  fi
  [[ -n "$cnes_batch" ]] || die 'batch CNES COMPLETED é obrigatório para Gold Serving'
  log "Gold Serving selecionado: doenças=${diseases}, anos=${years}, batch CNES=${cnes_batch}"
  if [[ "${NSS_NONINTERACTIVE:-0}" == 1 ]]; then
    log 'Confirmação interativa desabilitada; prosseguindo com a seleção informada.'
  else
    read -r -p 'Executar Gold Serving/PostgreSQL com esta seleção? [digite SIM]: ' confirm
    [[ "$confirm" == SIM ]] || die 'carga Gold Serving cancelada pelo operador'
  fi
  run_serving_with_progress "$diseases" "$years" "$cnes_batch"
}

run_clinical_pipeline() {
  step 'Gold clínica: leitura operacional e publicação do snapshot atual' \
    docker compose --profile clinical run --rm pipeline-clinical
}

run_historical_esporo_pipeline() {
  if [[ "${NSS_NONINTERACTIVE:-0}" != 1 ]]; then
    read -r -p 'Publicar a fonte histórica ESPORO versionada nesta imagem? [digite SIM]: ' confirm
    [[ "$confirm" == SIM ]] || die 'carga ESPORO histórica cancelada pelo operador'
  fi
  step 'Gold histórica ESPORO: publicar snapshot municipal' \
    docker compose --profile jobs run --rm --entrypoint python pipeline \
      -m app.pipeline.esporo.run --path /app/banco_sivs_esporo_animal_campos_23_09_26.xlsx --load
}

run_serving_with_progress() {
  local diseases="$1" years="$2" cnes_batch="$3"
  local -a disease_list year_list
  local disease year total completed=0 output_file pid started recent current_stage current_batch
  local phase percent remaining first_render
  IFS=',' read -r -a disease_list <<<"$diseases"
  IFS=',' read -r -a year_list <<<"$years"
  total=$(( ${#disease_list[@]} * ${#year_list[@]} ))
  first_render=1

  for disease in "${disease_list[@]}"; do
    for year in "${year_list[@]}"; do
      disease="${disease//[[:space:]]/}"
      year="${year//[[:space:]]/}"
      output_file=$(mktemp "${TMPDIR:-/tmp}/nss-serving.XXXXXX")
      started=$(date +%s)
      log "INÍCIO: Gold Serving ${disease}/${year}"
      docker compose --profile jobs run --rm --entrypoint python pipeline \
        -m app.pipeline.run_load --disease "$disease" --year "$year" \
        --catalog-root /data/reference/ibge --all-brazil \
        --cnes-batch-id "$cnes_batch" </dev/null >"$output_file" 2>&1 &
      pid=$!
      trap 'kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; rm -f "$output_file"; exit 130' INT TERM
      while kill -0 "$pid" 2>/dev/null; do
        recent=$(tail -n 100 "$output_file" 2>/dev/null || true)
        current_stage=$(printf '%s\n' "$recent" | awk '
/Iniciando carga SINAN/ { stage="início" }
/Bronze concluída/ { stage="Bronze" }
/Silver concluída/ { stage="Silver" }
/Gold: / { stage="Gold" }
/Gold concluída/ { stage="Gold" }
/Publicando snapshot/ { stage="publicação" }
/Postgres: snapshot publicado/ { stage="PostgreSQL" }
END { print stage }')
        current_batch=$(printf '%s\n' "$recent" | sed -n 's|.*batch_id=\([^/]*/\)data.parquet.*|\1|p' | tr -d '/' | tail -n 1)
        current_stage=${current_stage:-preparando}
        current_batch=${current_batch:-aguardando}
        case "$current_stage" in
          início) phase=5 ;; Bronze) phase=20 ;; Silver) phase=45 ;;
          Gold) phase=65 ;; publicação) phase=80 ;; PostgreSQL) phase=95 ;;
          *) phase=0 ;;
        esac
        percent=$(( (completed * 100 + phase) / total ))
        remaining=$((100 - percent))
        if [[ -t 1 ]]; then
          ((first_render == 0)) && printf '\033[1A'
          printf '\033[2K\r'
          progress_bar 'Gold Serving' "$percent" "$(( $(date +%s) - started ))"
          printf ' (%s/%s lotes concluídos; faltam %s%%)\n' "$completed" "$total" "$remaining"
          printf '\033[2K\r  atual: %s/%s | etapa: %s | lote SINAN: %s | lote CNES: %s' \
            "$disease" "$year" "$current_stage" "$current_batch" "$cnes_batch"
        else
          progress_bar 'Gold Serving' "$percent" "$(( $(date +%s) - started ))"
          printf ' (%s/%s lotes concluídos; faltam %s%%)\n' "$completed" "$total" "$remaining"
          printf '  atual: %s/%s | etapa: %s | lote SINAN: %s | lote CNES: %s\n' \
            "$disease" "$year" "$current_stage" "$current_batch" "$cnes_batch"
        fi
        first_render=0
        sleep 5
      done
      trap - INT TERM
      if wait "$pid"; then
        ((completed += 1))
        [[ -t 1 ]] && printf '\n'
        progress_bar 'Gold Serving' $((100 * completed / total)) "$(( $(date +%s) - started ))"
        printf ' (%s/%s lotes concluídos)\n' "$completed" "$total"
        sed -n '1,160p' "$output_file"
        log "CONCLUÍDO: Gold Serving ${disease}/${year}"
        rm -f "$output_file"
      else
        [[ -t 1 ]] && printf '\n'
        progress_bar 'Gold Serving' 100 "$(( $(date +%s) - started ))"
        printf '\n'
        sed -n '1,200p' "$output_file" >&2
        log "FALHOU: Gold Serving ${disease}/${year}"
        rm -f "$output_file"
        return 1
      fi
    done
  done
}

smoke_caddy() {
  local port="${NSS_HTTP_PORT:-8080}" attempt
  for attempt in {1..30}; do
    if curl -fsSI --max-time 3 "http://127.0.0.1:${port}/" >/dev/null 2>&1; then
      printf 'Caddy pronto após %ss\n' "$(( (attempt - 1) * 2 ))"
      return 0
    fi
    sleep 2
  done
  docker compose logs --tail=100 caddy frontend java >&2 || true
  return 1
}

pipeline_preflight() {
  local pipeline_image_mode="${NSS_PIPELINE_IMAGE_MODE:-${NSS_IMAGE_MODE:-digest}}"
  step 'preflight pipeline' docker compose --profile jobs run --rm --entrypoint python \
    -e POSTGRES_USER="${POSTGRES_ADMIN_USER}" \
    -e POSTGRES_PASSWORD="${POSTGRES_ADMIN_PASSWORD}" \
    -e POSTGRES_DB="${POSTGRES_DB}" \
    -e GRAFANA_ADMIN_USER="${GRAFANA_ADMIN_USER:-admin}" \
    -e GRAFANA_ADMIN_PASSWORD="${GRAFANA_ADMIN_PASSWORD}" \
    -e GRAFANA_DB_USER="${NSS_GRAFANA_DB_USER:-nss_grafana}" \
    -e GRAFANA_DB_PASSWORD="${NSS_GRAFANA_DB_PASSWORD:-${POSTGRES_ADMIN_PASSWORD}}" \
    -e NSS_PIPELINE_IMAGE="${NSS_PIPELINE_IMAGE}" \
    -e NSS_PIPELINE_IMAGE_MODE="${pipeline_image_mode}" \
    pipeline -m app.pipeline.preflight
}

run_pipeline() {
  local disease year scope
  read -r -p 'Doença (ex.: DENG): ' disease
  read -r -p 'Ano (ex.: 2024): ' year
  read -r -p 'Escopo [all-brazil]: ' scope
  scope=${scope:-all-brazil}
  [[ "${scope}" == 'all-brazil' ]] || die 'esta versão do menu aceita apenas all-brazil; use o comando manual para escopo parcial.'
  step "pipeline ${disease}/${year}" docker compose --profile jobs run --rm pipeline --disease "${disease}" --year "${year}" --all-brazil
}

run_cnes() {
  local workers checkpoint cnes_values
  cnes_values=$(NSS_RELEASE_MANIFEST="$RELEASE_MANIFEST" scripts/nss-release.sh cnes-values) ||
    die "não foi possível ler a configuração CNES do manifesto: ${RELEASE_MANIFEST}"
  IFS=$'\t' read -r workers checkpoint <<<"$cnes_values"
  [[ -n "$workers" && -n "$checkpoint" ]] || die 'manifesto CNES incompleto'
  log "CNES selecionado pelo manifesto: workers=${workers}, checkpoint=${checkpoint}"
  if [[ "${NSS_NONINTERACTIVE:-0}" == 1 ]]; then
    log 'Confirmação interativa desabilitada; prosseguindo com o manifesto.'
  else
    read -r -p 'Executar carga CNES nacional com esta configuração? [digite SIM]: ' confirm
    [[ "$confirm" == SIM ]] || die 'carga CNES cancelada pelo operador'
  fi
  run_cnes_with_progress "$workers" "$checkpoint"
}

run_cnes_with_progress() {
  local workers="$1" checkpoint="$2" output_file pid started elapsed
  local total completed failed status percent remaining snapshot
  output_file=$(mktemp "${TMPDIR:-/tmp}/nss-cnes.XXXXXX")
  started=$(date +%s)
  log 'INÍCIO: CNES nacional'
  docker compose --profile jobs run --rm --entrypoint python pipeline \
    -m app.pipeline.run_cnes \
    --catalog-root /data/reference/ibge \
    --all-brazil \
    --workers "${workers}" \
    --continue-on-error \
    --checkpoint "/data/checkpoints/${checkpoint}" </dev/null >"$output_file" 2>&1 &
  pid=$!
  trap 'kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; rm -f "$output_file"; exit 130' INT TERM
  while kill -0 "$pid" 2>/dev/null; do
    snapshot=$(docker compose --profile jobs run --rm --no-deps --entrypoint python pipeline -c \
      "from pathlib import Path; import json; p=Path('/data/checkpoints/${checkpoint}'); d=json.loads(p.read_text()) if p.exists() else {}; done=len(d.get('completed',{}))+len(d.get('failed',{})); total=len(d.get('municipios',[])); print(f'{total}\\t{len(d.get(\"completed\",{}))}\\t{len(d.get(\"failed\",{}))}\\t{d.get(\"status\",\"STARTING\")}')" \
      </dev/null 2>/dev/null || true)
    IFS=$'\t' read -r total completed failed status <<<"$snapshot"
    total=${total:-0}; completed=${completed:-0}; failed=${failed:-0}; status=${status:-STARTING}
    if ((total > 0)); then
      percent=$((100 * (completed + failed) / total))
      ((percent > 100)) && percent=100
      remaining=$((100 - percent))
      progress_bar 'CNES nacional' "$percent" "$(( $(date +%s) - started ))"
      printf ' (%s/%s processados; faltam %s%%; %s falhas; status=%s)' "$((completed + failed))" "$total" "$remaining" "$failed" "$status"
    else
      progress_bar 'CNES nacional' 0 "$(( $(date +%s) - started ))"
      printf ' (aguardando checkpoint)'
    fi
    sleep 5
  done
  trap - INT TERM
  if wait "$pid"; then
    progress_bar 'CNES nacional' 100 "$(( $(date +%s) - started ))"
    printf '\n'
    sed -n '1,160p' "$output_file"
    log "CONCLUÍDO: CNES nacional ($(( $(date +%s) - started ))s)"
    rm -f "$output_file"
  else
    progress_bar 'CNES nacional' 100 "$(( $(date +%s) - started ))"
    printf '\n'
    sed -n '1,200p' "$output_file" >&2
    log "FALHOU: CNES nacional ($(( $(date +%s) - started ))s)"
    rm -f "$output_file"
    return 1
  fi
}

start_web() {
  step 'frontend, Caddy, Prometheus, Pushgateway e Grafana' docker compose up -d frontend caddy prometheus pushgateway grafana
  step 'smoke Caddy' smoke_caddy
}

contract_test() {
  local base_url="${NSS_CONTRACT_BASE_URL:-http://127.0.0.1:${NSS_HTTP_PORT:-8080}}"
  local email="${NSS_CONTRACT_EMAIL:-${BOOTSTRAP_ADMIN_EMAIL:-}}"
  local password="${NSS_CONTRACT_PASSWORD:-${BOOTSTRAP_ADMIN_PASSWORD:-}}"
  local samples="${NSS_CONTRACT_SAMPLES:-20}" max_time="${NSS_CONTRACT_MAX_TIME:-20}"
  local tmp login_body login_status token
  [[ -n "$email" && -n "$password" ]] || die 'configure NSS_CONTRACT_EMAIL/PASSWORD ou BOOTSTRAP_ADMIN_EMAIL/PASSWORD'
  [[ "$samples" =~ ^[1-9][0-9]*$ ]] || die 'NSS_CONTRACT_SAMPLES deve ser inteiro positivo'
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/nss-contract.XXXXXX")
  trap 'rm -rf "${tmp:-}"; trap - RETURN' RETURN
  log "Contrato HTTP: base=${base_url}; amostras=${samples}; timeout=${max_time}s"

  login_status=$(curl -sS -o "$tmp/login.json" -w '%{http_code}' --max-time "$max_time" \
    -H 'Content-Type: application/json' -X POST "$base_url/api/v1/auth/login" \
    --data "$(jq -nc --arg email "$email" --arg password "$password" '{email:$email,password:$password,replaceExistingSession:true}')") || {
      log 'FALHA transporte/timeout: login não concluiu'; return 1;
    }
  [[ "$login_status" == 200 ]] || {
    log "FALHA aplicação: login retornou HTTP ${login_status}"; sed -n '1,3p' "$tmp/login.json" >&2; return 1;
  }
  token=$(jq -er '.accessToken // empty' "$tmp/login.json") || die 'FALHA contrato: login 200 sem accessToken'

  local request_name="$1" request_path="$2" response_file="$tmp/response.json" timings="$tmp/timings" \
    i status elapsed curl_error
  : >"$timings"
  for ((i=1; i<=samples; i++)); do
    curl_error=''
    if ! response_meta=$(curl -sS -o "$response_file" -w '%{http_code} %{time_total}' \
      --max-time "$max_time" -H "Authorization: Bearer ${token}" "$base_url${request_path}" 2>"$tmp/curl.err"); then
      curl_error=$(cat "$tmp/curl.err")
      if grep -qi 'timed out' <<<"$curl_error"; then
        log "FALHA timeout: ${request_name} (amostra ${i}/${samples})"; return 1
      fi
      log "FALHA transporte: ${request_name}: ${curl_error}"; return 1
    fi
    read -r status elapsed <<<"$response_meta"
    [[ "$status" == 200 ]] || {
      log "FALHA aplicação: ${request_name} retornou HTTP ${status} (amostra ${i}/${samples})"
      sed -n '1,3p' "$response_file" >&2
      return 1
    }
    awk -v value="$elapsed" 'BEGIN { printf "%.3f\n", value * 1000 }' >>"$timings"
  done
  local p95
  p95=$(sort -n "$timings" | awk -v n="$samples" 'NR == int((n * 95 + 99) / 100) { print; exit }')
  log "${request_name}: HTTP 200; p95=${p95}ms; amostras=${samples}"

  case "$request_name" in
    metadata)
      jq -e '
        (.availableYears | type == "array") and
        (.availableMonthsByYear | type == "object") and
        (.supportedGeographies | type == "array") and
        (.supportedAgeBands | type == "array") and
        (.supportedSexes | type == "array") and
        (.municipalityOnlyScopes | type == "array") and
        (.availableMonthsByYear["2023"] | type == "array") and
        (.availableMonthsByYear["2024"] | type == "array") and
        (.availableMonthsByYear["2025"] | type == "array") and
        (.availableMonthsByYear["2026"] | type == "array") and
        ([2023,2024,2025,2026] - .availableYears | length == 0)
      ' "$response_file" >/dev/null || die 'FALHA contrato: metadata RAIV sem os anos/meses-alvo'
      jq -e '
        (.availableMonthsByDiseaseAndYear | type == "object") and
        ([.availableMonthsByDiseaseAndYear | to_entries[]? | .value | to_entries[]? | .value] | length > 0) and
        ([.availableMonthsByDiseaseAndYear | to_entries[]? | .value | to_entries[]? | .value | select(type != "array")] | length == 0) and
        ([.availableMonthsByDiseaseAndYear | to_entries[]? | .value | to_entries[]? | .value[]? | select(type != "number" or . < 1 or . > 12 or floor != .)] | length == 0)
      ' "$response_file" >/dev/null || die 'FALHA contrato: metadata sem mapa availableMonthsByDiseaseAndYear válido'
      ;;
    diseases)
      jq -e '(.items | type == "array") and (all(.items[]; type == "string"))' "$response_file" >/dev/null \
        || die 'FALHA contrato: diseases sem items[] de strings'
      ;;
    epidemiology)
      jq -e '(.metric == "notifications") and (.totalNotifications | type == "number") and (.items | type == "array")' "$response_file" >/dev/null \
        || die 'FALHA contrato: epidemiologia sem metric/totalNotifications/items'
      ;;
    animal-metadata)
      jq -e '
        .sourceDataset == "ESPORO_HISTORICAL_GABRIEL" and
        (.publishedAt | type == "string" and length > 0) and
        (.publicationFingerprint | type == "string" and length > 0) and
        (.coverage.eligibleRecords | type == "number") and
        (.coverage.mappedRecords | type == "number") and
        (.availableMonthsByYear | type == "object") and
        ((.coverage.unavailableDimensions | index("NEIGHBORHOOD")) != null) and
        ((.coverage.unavailableDimensions | index("DISTRICT")) != null)
      ' "$response_file" >/dev/null || die 'FALHA contrato: metadata ESPORO inválida ou sem escopo municipal'
      ;;
    animal-clinical-metadata)
      jq -e '
        .sourceDataset == "VET_WEB_VERIFIED" and
        (.publishedAt | type == "string" and length > 0) and
        (.publicationFingerprint | type == "string" and length > 0) and
        (.coverage.status == "NO_DATA" or .coverage.status == "AVAILABLE" or .coverage.status == "PARTIAL") and
        (.coverage.eligibleRecords | type == "number") and
        (.availableYears | type == "array") and
        (.availableMonthsByYear | type == "object") and
        (.municipalityOnlyScopes | type == "array")
      ' "$response_file" >/dev/null || die 'FALHA contrato: metadata clínica inválida ou estado de cobertura desconhecido'
      ;;
    animal-clinical-epidemiology)
      jq -e '
        .metric == "notifications" and
        .sourceDataset == "VET_WEB_VERIFIED" and
        .geographicLevel == "MUNICIPALITY" and
        .geographicBasis == "NOTIFICATION_MUNICIPALITY" and
        (.publishedAt | type == "string" and length > 0) and
        (.items | type == "array") and
        (.coverage.status == "NO_DATA" or .coverage.status == "AVAILABLE" or .coverage.status == "PARTIAL")
      ' "$response_file" >/dev/null || die 'FALHA contrato: Gold clínica inválida ou estado de cobertura desconhecido'
      ;;
    animal-epidemiology)
      jq -e '
        .metric == "notifications" and
        .sourceDataset == "ESPORO_HISTORICAL_GABRIEL" and
        .geographicLevel == "MUNICIPALITY" and
        .geographicBasis == "NOTIFICATION_MUNICIPALITY" and
        (.items | type == "array") and
        (.coverage.eligibleRecords | type == "number")
      ' "$response_file" >/dev/null || die 'FALHA contrato: mapa ESPORO inválido ou fora da granularidade municipal'
      ;;
  esac
}

contract_test_all() {
  contract_test metadata '/api/v1/epidemiology/metadata?disease=RAIV'
  contract_test diseases '/api/v1/diseases'
  contract_test epidemiology '/api/v1/epidemiology/municipalities?disease=RAIV&year=2023&month=1'
  contract_test animal-metadata '/api/v1/animal/epidemiology/metadata?sourceDataset=ESPORO_HISTORICAL_GABRIEL'
  contract_test animal-epidemiology '/api/v1/animal/epidemiology/municipalities?sourceDataset=ESPORO_HISTORICAL_GABRIEL'
  contract_test animal-clinical-metadata '/api/v1/animal/epidemiology/metadata?sourceDataset=VET_WEB_VERIFIED'
  contract_test animal-clinical-epidemiology '/api/v1/animal/epidemiology/municipalities?sourceDataset=VET_WEB_VERIFIED'
  log 'CONCLUÍDO: contrato HTTP humano RAIV, ESPORO histórico e Gold clínica municipal'
}

status() {
  local compose_args=(--env-file "$ENV_FILE")
  local project="${COMPOSE_PROJECT_NAME:-nss-v1}"
  [[ -n "${COMPOSE_PROJECT_NAME:-}" ]] && compose_args+=(--project-name "$project")
  log "Projeto Compose: ${project}"
  docker compose "${compose_args[@]}" ps --all || log 'Não foi possível consultar os serviços; verifique Docker/Compose e o .env.'
  printf '\nPortas locais:\n'
  ss -lnt 2>/dev/null | awk -v ports=":${NSS_HTTP_PORT:-8080}|:${NSS_GRAFANA_PORT:-3000}|:${NSS_PROMETHEUS_PORT:-9090}|:${NSS_PUSHGATEWAY_PORT:-9091}|:6379" 'NR==1 || $0 ~ ports' || true
  printf '\nRecursos:\n'
  local container_ids=()
  mapfile -t container_ids < <(docker compose "${compose_args[@]}" ps -q)
  if ((${#container_ids[@]})); then
    docker stats --no-stream --format 'table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}' "${container_ids[@]}" 2>/dev/null || true
  else
    log "Nenhum container em execução no projeto ${project}."
  fi
}

diagnose() {
  local compose_args=(--env-file "$ENV_FILE")
  local project="${COMPOSE_PROJECT_NAME:-nss-v1}"
  [[ -n "${COMPOSE_PROJECT_NAME:-}" ]] && compose_args+=(--project-name "$project")
  log 'Diagnóstico de configuração'
  docker compose "${compose_args[@]}" config --quiet && log 'compose.yaml: OK' || log 'compose.yaml: INVÁLIDO'
  log 'DNS interno e Redis'
  docker compose "${compose_args[@]}" exec -T java getent hosts redis 2>/dev/null || log 'Java ainda não está em execução'
  docker compose "${compose_args[@]}" exec -T redis redis-cli ping 2>/dev/null || log 'Redis não responde'
  log 'HTTP local'
  curl -fsS -o /dev/null -w 'Caddy HTTP %{http_code}, %{time_total}s\n' http://127.0.0.1:"${NSS_HTTP_PORT:-8080}"/ || true
  log 'Logs recentes'
  docker compose "${compose_args[@]}" logs --tail=40 java redis redis-rate-limit redis-analytics caddy frontend
}

show_state() {
  printf 'Arquivo de estado: %s\n' "$STATE_FILE"
  if [[ -f "$STATE_FILE" ]]; then sed 's/^/  [concluído] /' "$STATE_FILE"; else echo '  nenhum estado persistido'; fi
}

if [[ "${1:-}" == "up" || "${1:-}" == "resume" ]]; then
  # Carrega o ambiente no processo principal. As etapas executadas por `step`
  # rodam em background e não conseguem devolver exports ao menu pai.
  require_env
  bootstrap_tty
  exit 0
fi
if [[ "${1:-}" == "status" ]]; then require_env; show_state; status; exit 0; fi
if [[ "${1:-}" == "reset-state" ]]; then state_reset; exit 0; fi
if [[ "${1:-}" == "contract-test" ]]; then require_env; contract_test_all; exit 0; fi
if [[ "${1:-}" == "schema-contract-test" ]]; then require_env; NSS_RELEASE_MANIFEST="$RELEASE_MANIFEST" scripts/schema-contract-test.sh; exit 0; fi

menu() {
  while true; do
    cat <<'EOF'

NSS deployment
  1) verificar pré-requisitos e Compose
  2) construir imagens Java/frontend/pipeline
  3) Apagar o Banco de dados
  4) subir PostgreSQL e provisionar roles
  5) subir Redis, schema central e Java
  6) preflight da pipeline
  7) verificar catálogo IBGE ativo
  8) atualizar release/catálogo IBGE
  9) verificar carga CNES
  10) baixar/atualizar carga CNES nacional
  11) verificar manifestos Parquet SINAN
  12) verificar/baixar atualizações Parquet SINAN
  13) executar Gold Serving/PostgreSQL
  14) subir frontend, Caddy e observabilidade
  15) validar contrato HTTP e p95
  16) status e diagnóstico
  17) mostrar máquina de estados
  18) limpar estado persistido
  19) sair
  20) apagar todos os recursos Docker
  21) publicar snapshot da Gold veterinária clínica
  22) publicar snapshot histórico municipal ESPORO
EOF
    read -r -p 'Escolha: ' choice
    case "${choice}" in
      1) step 'pré-requisitos' check_prerequisites ;;
      2) build_images ;;
      3) erase_database ;;
      4) start_database ;;
      5) start_java ;;
      6) pipeline_preflight ;;
      7) catalog_status ;;
      8) refresh_ibge ;;
      9) cnes_status ;;
      10) run_cnes ;;
      11) parquet_status ;;
      12) update_sinan ;;
      13) run_serving_load ;;
      14) start_web ;;
      15) contract_test_all ;;
      16) status; diagnose ;;
      17) show_state ;;
      18) read -r -p 'Digite LIMPAR para confirmar: ' confirm; [[ "$confirm" == LIMPAR ]] && state_reset || log 'Estado preservado.' ;;
      19) return 0 ;;
      20) purge_docker ;;
      21) run_clinical_pipeline ;;
      22) run_historical_esporo_pipeline ;;
      *) log 'Opção inválida.' ;;
    esac
  done
}

# O menu também precisa manter as variáveis carregadas entre operações. Sem
# isso, a opção 1 valida o ambiente em um processo filho e a opção 3 pode
# encontrar POSTGRES_ADMIN_USER/POSTGRES_DB indefinidas.
require_env
menu

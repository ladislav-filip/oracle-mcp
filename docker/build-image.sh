#!/usr/bin/env bash
# Sestaví vlastní Oracle XE image s eshop schématem, daty a účty.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${PROJECT_ROOT}"

IMAGE_TAG="${IMAGE_TAG:-oracle-mcp/eshop-xe:21.3.0}"
BASE_IMAGE="${BASE_IMAGE:-container-registry.oracle.com/database/express:21.3.0-xe}"
BUILD_CONTAINER="${BUILD_CONTAINER:-oracle-mcp-build}"
TIMEOUT_MINUTES="${TIMEOUT_MINUTES:-35}"
EXPORT_ORADATA="${EXPORT_ORADATA:-0}"

load_env() {
  local key="$1" default="$2"
  if [[ -f .env ]]; then
    local line
    line="$(grep -E "^${key}=" .env | tail -n1 || true)"
    if [[ -n "${line}" ]]; then
      printf '%s' "${line#*=}"
      return
    fi
  fi
  printf '%s' "${default}"
}

ORACLE_PWD="$(load_env ORACLE_PWD OracleDev1)"
ESHOP_SCHEMA_PWD="$(load_env ESHOP_SCHEMA_PWD EshopSchema1)"
ESHOP_READER_PWD="$(load_env ESHOP_READER_PWD EshopReader1)"
ESHOP_ADMIN_PWD="$(load_env ESHOP_ADMIN_PWD EshopAdmin1)"

log() { printf '[build-image] %s\n' "$*"; }

get_product_count() {
  docker exec "${BUILD_CONTAINER}" bash -c "sqlplus -s eshop_reader/${ESHOP_READER_PWD}@XEPDB1 <<'EOSQL'
SET HEADING OFF FEEDBACK OFF PAGESIZE 0 TRIMSPOOL ON
SELECT COUNT(*) FROM eshop.products;
EXIT;
EOSQL" 2>/dev/null | tr -cd '0-9'
}

run_bootstrap() {
  log "Spouštím init skripty ručně (startup mount)…"
  docker exec -e "ESHOP_SCHEMA_PWD=${ESHOP_SCHEMA_PWD}" -e "ESHOP_READER_PWD=${ESHOP_READER_PWD}" -e "ESHOP_ADMIN_PWD=${ESHOP_ADMIN_PWD}" \
    "${BUILD_CONTAINER}" bash /opt/oracle/scripts/startup/00_init_users.sh
  docker exec "${BUILD_CONTAINER}" bash -c "sqlplus -s / as sysdba @/opt/oracle/scripts/startup/01_schema.sql"
  docker exec "${BUILD_CONTAINER}" bash -c "sqlplus -s / as sysdba @/opt/oracle/scripts/startup/02_seed.sql"
  docker exec "${BUILD_CONTAINER}" bash -c "sqlplus -s / as sysdba @/opt/oracle/scripts/startup/03_users.sql"
}

wait_for_eshop() {
  local deadline=$((SECONDS + TIMEOUT_MINUTES * 60))
  local ready=0
  local bootstrap_tried=0

  while (( SECONDS < deadline )); do
    if docker logs "${BUILD_CONTAINER}" 2>&1 | grep -q 'DATABASE IS READY TO USE'; then
      ready=1
    fi

    if (( ready == 1 )); then
      local count
      count="$(get_product_count)"

      if [[ "${count}" == "8" ]]; then
        log "Eshop ověřen (${count} produktů)."
        return 0
      fi

      if [[ "${count}" == "0" && bootstrap_tried -eq 0 ]]; then
        bootstrap_tried=1
        run_bootstrap
      fi
    fi

    sleep 10
  done

  local last_count
  last_count="$(get_product_count)"
  log "Poslední počet produktů: ${last_count:-nelze přečíst}"
  log "Timeout – poslední logy kontejneru:"
  docker logs --tail 80 "${BUILD_CONTAINER}" || true
  return 1
}

log "Odstraňuji starý build kontejner (pokud existuje)…"
docker rm -f "${BUILD_CONTAINER}" >/dev/null 2>&1 || true

log "Spouštím inicializaci (${BASE_IMAGE})…"
docker run -d --name "${BUILD_CONTAINER}" \
  -e "ORACLE_PWD=${ORACLE_PWD}" \
  -e "ESHOP_SCHEMA_PWD=${ESHOP_SCHEMA_PWD}" \
  -e "ESHOP_READER_PWD=${ESHOP_READER_PWD}" \
  -e "ESHOP_ADMIN_PWD=${ESHOP_ADMIN_PWD}" \
  -v "${SCRIPT_DIR}/startup:/opt/oracle/scripts/startup:ro" \
  "${BASE_IMAGE}" >/dev/null

log "Čekám na vytvoření databáze a seed eshopu (max. ${TIMEOUT_MINUTES} min)…"
wait_for_eshop

log "Ukončuji kontejner (checkpoint dat)…"
docker stop -t 180 "${BUILD_CONTAINER}" >/dev/null

if [[ "${EXPORT_ORADATA}" == "1" ]]; then
  log "Exportuji oradata do docker/.build/oradata …"
  rm -rf "${SCRIPT_DIR}/.build/oradata"
  mkdir -p "${SCRIPT_DIR}/.build"
  docker cp "${BUILD_CONTAINER}:/opt/oracle/oradata" "${SCRIPT_DIR}/.build/oradata"
  log "Spouštím docker build -f docker/Dockerfile …"
  docker build -f "${SCRIPT_DIR}/Dockerfile" -t "${IMAGE_TAG}" "${SCRIPT_DIR}"
else
  log "Vytvářím image přes docker commit …"
  docker commit "${BUILD_CONTAINER}" "${IMAGE_TAG}" >/dev/null
fi

docker rm "${BUILD_CONTAINER}" >/dev/null
log "Hotovo: ${IMAGE_TAG}"
log "Spuštění: docker compose -f docker-compose.prebuilt.yml up -d"

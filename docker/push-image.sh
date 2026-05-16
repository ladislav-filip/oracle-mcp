#!/usr/bin/env bash
# Otaguje a pushne oracle-mcp/eshop-xe na Docker Hub.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${PROJECT_ROOT}"

DOCKERHUB_USER="${DOCKERHUB_USER:-${1:-}}"
LOCAL_IMAGE="${LOCAL_IMAGE:-oracle-mcp/eshop-xe:21.3.0}"
REMOTE_NAME="${REMOTE_NAME:-oracle-xe-mcp}"
TAG="${TAG:-21.3.0}"
ALSO_LATEST="${ALSO_LATEST:-0}"

load_env() {
  local key="$1"
  if [[ -f .env ]]; then
    local line
    line="$(grep -E "^${key}=" .env | tail -n1 || true)"
    if [[ -n "${line}" ]]; then
      printf '%s' "${line#*=}"
      return
    fi
  fi
  printf ''
}

if [[ -z "${DOCKERHUB_USER}" ]]; then
  DOCKERHUB_USER="$(load_env DOCKERHUB_USER)"
fi

if [[ -z "${DOCKERHUB_USER}" ]]; then
  echo "Zadejte Docker Hub uzivatele: DOCKERHUB_USER=<user> ./docker/push-image.sh" >&2
  exit 1
fi

REMOTE_IMAGE="${DOCKERHUB_USER}/${REMOTE_NAME}:${TAG}"

echo "[push-image] Kontroluji lokalni image ${LOCAL_IMAGE} ..."
docker image inspect "${LOCAL_IMAGE}" >/dev/null

echo "[push-image] Tag: ${REMOTE_IMAGE}"
docker tag "${LOCAL_IMAGE}" "${REMOTE_IMAGE}"

if [[ "${ALSO_LATEST}" == "1" ]]; then
  echo "[push-image] Tag: ${DOCKERHUB_USER}/${REMOTE_NAME}:latest"
  docker tag "${LOCAL_IMAGE}" "${DOCKERHUB_USER}/${REMOTE_NAME}:latest"
fi

echo "[push-image] Push ${REMOTE_IMAGE} (muze trvat dlouho, ~19 GB) ..."
docker push "${REMOTE_IMAGE}"

if [[ "${ALSO_LATEST}" == "1" ]]; then
  docker push "${DOCKERHUB_USER}/${REMOTE_NAME}:latest"
fi

echo "[push-image] Hotovo."
echo "Repozitar: https://hub.docker.com/r/${DOCKERHUB_USER}/${REMOTE_NAME}"
echo "Pull: docker pull ${REMOTE_IMAGE}"
echo "README na Hub: rucne z docker/hub-README.md (Repository -> Edit)"

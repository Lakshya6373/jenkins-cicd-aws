#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="${SCRIPT_DIR}/../terraform"

log() { echo "[destroy] $*"; }

read -r -p "[destroy] Remove Jenkins from the cluster? [y/N] " reply
case "${reply}" in
  [yY][eE][sS]|[yY]) ;;
  *) log "Aborted."; exit 0 ;;
esac

cd "${TERRAFORM_DIR}"
terraform destroy -auto-approve

kubectl delete namespace jenkins --ignore-not-found || true
log "Jenkins removed."

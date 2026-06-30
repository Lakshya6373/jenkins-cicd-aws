#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="${SCRIPT_DIR}/../terraform"

log() { echo "[deploy] $*"; }

log "Verifying cluster access..."
kubectl get nodes > /dev/null 2>&1 || { echo "ERROR: Cannot reach cluster."; exit 1; }

log "Initializing Terraform..."
cd "${TERRAFORM_DIR}"
terraform init

log "Applying Jenkins deployment..."
terraform apply -auto-approve

log "Waiting for Jenkins to be ready..."
kubectl wait --for=condition=Ready pods -l app.kubernetes.io/name=jenkins -n jenkins --timeout=300s || true

PASSWORD=$(kubectl exec -n jenkins svc/jenkins -- cat /run/secrets/additional/chart-admin-password 2>/dev/null || echo "check-manually")

log "Jenkins deployed."
echo ""
echo "Access Jenkins:"
echo "  kubectl port-forward svc/jenkins -n jenkins 8080:8080"
echo "  URL: http://localhost:8080"
echo "  User: admin"
echo "  Password: ${PASSWORD}"

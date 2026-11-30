#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="$ROOT_DIR/docs/evidencia"
PROJECT_ID="${PROJECT_ID:-manlab01}"
REGION="${REGION:-us-central1}"
CLUSTER_NAME="${CLUSTER_NAME:-gke002}"
AR_IMAGE="${AR_IMAGE:-us-central1-docker.pkg.dev/manlab01/registry002/quotes-api}"
PUBLIC_URL="${PUBLIC_URL:-https://136.69.79.233.sslip.io}"
FAILED=0

mkdir -p "$OUT_DIR"

capture() {
  local file="$1"
  shift
  {
    printf '$ '
    printf '%q ' "$@"
    printf '\n\n'
    "$@"
  } > "$OUT_DIR/$file" 2>&1 || {
    local status=$?
    printf '\n[ERROR] El comando terminó con código %s.\n' "$status" >> "$OUT_DIR/$file"
    FAILED=1
  }
}

{
  printf 'Fecha UTC: '
  date -u '+%Y-%m-%dT%H:%M:%SZ'
  printf 'Proyecto configurado: '
  gcloud config get-value project 2>/dev/null || true
  printf 'Contexto Kubernetes: '
  kubectl config current-context 2>/dev/null || true
  printf 'Commit local: '
  git -C "$ROOT_DIR" rev-parse --short HEAD 2>/dev/null || true
  printf 'URL pública: %s\n' "$PUBLIC_URL"
} > "$OUT_DIR/00-entorno.txt"

echo "Conectando al clúster $CLUSTER_NAME..."
capture "00-credenciales-cluster.txt" gcloud container clusters get-credentials "$CLUSTER_NAME" --region "$REGION" --project "$PROJECT_ID"

capture "01-kubernetes.txt" kubectl get pods,svc,ingress -A -o wide
capture "02-gateway-httproute.txt" kubectl get gateway,httproute -n quotes -o wide
capture "03-hpa.txt" kubectl get hpa -n quotes
capture "04-artifact-registry.txt" gcloud artifacts docker images list "$AR_IMAGE" --include-tags --project "$PROJECT_ID"
capture "05-monitoring-dashboard.txt" gcloud monitoring dashboards list --project "$PROJECT_ID"
capture "06-monitoring-alertas.txt" gcloud monitoring policies list --project "$PROJECT_ID"
capture "07-cloud-armor.txt" gcloud compute security-policies describe armor002 --global --project "$PROJECT_ID"
capture "08-cloud-armor-backend.txt" kubectl get gcpbackendpolicy backend-security-002 -n quotes -o yaml
capture "09-psc.txt" gcloud compute forwarding-rules describe psc002-endpoint --region "$REGION" --project "$PROJECT_ID" --format "yaml(name,IPAddress,pscConnectionStatus,pscConnectionId)"
capture "10-health.txt" curl --fail --show-error --silent --include --max-time 30 "$PUBLIC_URL/health"
capture "11-quotes.txt" curl --fail --show-error --silent --include --max-time 30 "$PUBLIC_URL/quotes"

if [[ "${RUN_POST_TEST:-false}" == "true" ]]; then
  TEST_PAIR="PRUEBA-ENTREGA-$(date -u '+%Y%m%dT%H%M%SZ')"
  PAYLOAD="$(printf '{"pair":"%s","buy":3.70,"sell":3.75,"source":"prueba-tecnica"}' "$TEST_PAIR")"
  printf 'Par de prueba: %s\\n' "$TEST_PAIR" > "$OUT_DIR/12-post-test-pair.txt"

  if ! curl --fail --show-error --silent --include --max-time 30 \
    -X POST "$PUBLIC_URL/quotes" \
    -H "Content-Type: application/json" \
    --data "$PAYLOAD" > "$OUT_DIR/12-post-quotes.txt" 2>&1; then
    printf '\\n[ERROR] Falló POST /quotes.\\n' >> "$OUT_DIR/12-post-quotes.txt"
    FAILED=1
  fi

  if ! curl --fail --show-error --silent --include --max-time 30 \
    --get --data-urlencode "pair=$TEST_PAIR" "$PUBLIC_URL/quotes" \
    > "$OUT_DIR/13-get-test-quote.txt" 2>&1; then
    printf '\\n[ERROR] Falló GET /quotes para el registro de prueba.\\n' >> "$OUT_DIR/13-get-test-quote.txt"
    FAILED=1
  fi

  echo "POST /quotes ejecutado. El registro sintético queda en Atlas; elimínalo después de guardar la evidencia."
else
  echo "POST /quotes omitido. Para probar escritura, ejecuta RUN_POST_TEST=true ./scripts/collect-evidence.sh"
fi

echo
echo "Evidencias guardadas en: $OUT_DIR"
printf 'Archivos generados:\n'
find "$OUT_DIR" -maxdepth 1 -type f -name '*.txt' -print | sort

if [[ "$FAILED" -ne 0 ]]; then
  echo
  echo "Hay comandos que fallaron. Revisa los archivos marcados con [ERROR]."
  exit 1
fi

echo
echo "Captura completada. Revisa los TXT antes de publicarlos y no agregues secretos."

#!/bin/sh
# Usage: DOCKERHUB_USER=<user> TAG=<tag> scripts/deploy.sh
# Needs DB_PASSWORD, JWT_SECRET and GRAFANA_PASSWORD on the first run.
set -eu
cd "$(dirname "$0")/.."
: "${DOCKERHUB_USER:?}" "${TAG:?}"
apply() { kubectl apply -f -; }

for ns in hms monitoring; do
  kubectl create namespace "$ns" --dry-run=client -o yaml | apply
done
if ! kubectl -n hms get secret hms-secrets >/dev/null 2>&1; then
  kubectl -n hms create secret generic hms-secrets \
    --from-literal=DB_PASSWORD="${DB_PASSWORD:?}" --from-literal=JWT_SECRET="${JWT_SECRET:?}"
fi
if ! kubectl -n monitoring get secret grafana-admin >/dev/null 2>&1; then
  kubectl -n monitoring create secret generic grafana-admin --from-literal=password="${GRAFANA_PASSWORD:?}"
fi
kubectl -n hms create configmap mysql-init --from-file=database --dry-run=client -o yaml | apply
kubectl -n monitoring create configmap prometheus-config --from-file=monitoring/prometheus.yml --dry-run=client -o yaml | apply
kubectl -n monitoring create configmap grafana-provisioning --from-file=monitoring/datasource.yml \
  --from-file=monitoring/provider.yml --dry-run=client -o yaml | apply
kubectl -n monitoring create configmap grafana-dashboards --from-file=monitoring/dashboards --dry-run=client -o yaml | apply

for f in k8s/*.yaml; do
  sed -e "s|\${DOCKERHUB_USER}|$DOCKERHUB_USER|g" -e "s|\${TAG}|$TAG|g" "$f" | apply
done
kubectl apply -f monitoring/monitoring.yaml

for d in mysql auth-service appointment-service frontend; do
  kubectl -n hms rollout status "deployment/$d" --timeout=600s
done
for d in prometheus kube-state-metrics grafana; do
  kubectl -n monitoring rollout status "deployment/$d" --timeout=600s
done

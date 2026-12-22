#!/bin/sh
# Scaling, recovery, rolling-update and monitoring evidence, taken while the pipeline's cleanup delay runs.
# Usage (as the jenkins user, in the job workspace): experiments.sh DOCKERHUB_USER RUNNING_TAG PREVIOUS_TAG
set -u
cd "$(dirname "$0")/.."
export DOCKERHUB_USER=$1; tag=$2 previous=$3
out=reports/aws; mkdir -p "$out" reports/load && chmod 777 "$out" reports/load
max_replicas() {
  for h in auth-service appointment-service; do
    kubectl -n hms patch hpa "$h" -p "{\"spec\":{\"maxReplicas\":$1}}"
  done
}
kubectl -n hms wait --for=jsonpath='{.status.currentMetrics[0].resource.current.averageUtilization}' hpa --all --timeout=120s
start=$(date +%s)000
sh scripts/loadtest.sh aws_normal 5 60 > "$out/load_normal.txt" 2>&1
max_replicas 1
sh scripts/loadtest.sh aws_fixed 60 120 > "$out/load_fixed.txt" 2>&1
# The autoscaler acts on the last CPU reading. Wait until it is low again, so that the scaling run starts
# from one replica and is not scaled by the previous test.
for i in $(seq 30); do
  sleep 5
  busy=$(kubectl -n hms get hpa -o jsonpath='{range .items[*]}{.status.currentMetrics[0].resource.current.averageUtilization}{"\n"}{end}' | awk '$1 >= 40' | wc -l)
  [ "$busy" -eq 0 ] && break
done
kubectl -n hms get hpa > "$out/before_scaling.txt"
max_replicas 5
sh scripts/loadtest.sh aws_scaling 60 120 > "$out/load_scaling.txt" 2>&1
kubectl -n hms describe hpa auth-service | sed -n '/Events/,$p' > "$out/hpa_events.txt"
sh scripts/crash_test.sh auth-service > "$out/crash.txt" 2>&1
docker run --rm --network minikube -v "$PWD/scripts:/s:ro" -v "$PWD/$out:/out" "hms-selenium:$tag" \
  python /s/screenshots.py /out "$start" "$(date +%s)000"
TAG=$previous sh scripts/rolling_test.sh > "$out/rollback.txt" 2>&1
TAG=$tag sh scripts/rolling_test.sh > "$out/rolling.txt" 2>&1
kubectl -n hms get deploy,hpa,pods -o wide > "$out/resources.txt"
echo EXPERIMENTS=done

#!/bin/sh
# Usage: DOCKERHUB_USER=u TAG=new rolling_test.sh   Deploys TAG while probing availability.
set -eu
cd "$(dirname "$0")/.."
root=$(pwd -W 2>/dev/null || pwd); out=$(mktemp)
images() { kubectl -n hms get deploy -o custom-columns=DEPLOYMENT:.metadata.name,IMAGE:.spec.template.spec.containers[0].image; }
images
MSYS_NO_PATHCONV=1 docker run --rm --network minikube -v "$root/scripts:/s:ro" python:3.11-slim \
  python /s/probe.py http://minikube:30080 50 > "$out" 2>&1 &
probe=$!
until grep -q started "$out"; do sleep 0.5; done
date '+%T deploying '"$TAG"
sh scripts/deploy.sh | grep -E 'successfully rolled out|configured'
date '+%T rollout complete'
images
kubectl -n hms rollout history deployment/auth-service
wait $probe; cat "$out"; rm -f "$out"

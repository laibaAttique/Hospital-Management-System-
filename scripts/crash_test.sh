#!/bin/sh
# Usage: crash_test.sh DEPLOYMENT   Force-kills one pod while probing availability.
set -eu
cd "$(dirname "$0")/.."
root=$(pwd -W 2>/dev/null || pwd); out=$(mktemp)
MSYS_NO_PATHCONV=1 docker run --rm --network minikube -v "$root/scripts:/s:ro" python:3.11-slim \
  python /s/probe.py http://minikube:30080 30 > "$out" 2>&1 &
probe=$!
until grep -q started "$out"; do sleep 0.5; done
sleep 2
kubectl -n hms get pods -l "app=$1"
pod=$(kubectl -n hms get pods -l "app=$1" -o jsonpath='{.items[0].metadata.name}')
date '+%T killing '"$pod"
kubectl -n hms delete pod "$pod" --grace-period=0 --force 2>/dev/null
sleep 1; kubectl -n hms get pods -l "app=$1"
kubectl -n hms rollout status "deployment/$1" --timeout=60s
date '+%T recovered'
kubectl -n hms get pods -l "app=$1"
wait $probe; cat "$out"; rm -f "$out"

#!/bin/sh
# Usage: loadtest.sh NAME USERS SECONDS
# Runs Locust outside the cluster, on the minikube Docker network, against the frontend NodePort.
# Writes reports/load/NAME_stats.csv, NAME_stats_history.csv and NAME_hpa.csv.
set -eu
cd "$(dirname "$0")/.."
name=$1 users=$2 seconds=$3
root=$(pwd -W 2>/dev/null || pwd)
mkdir -p reports/load && chmod 777 reports/load
sh scripts/watch_hpa.sh "$seconds" > "reports/load/${name}_hpa.csv" &
MSYS_NO_PATHCONV=1 docker run --rm --network minikube \
  -v "$root/loadtest:/mnt/locust:ro" -v "$root/reports/load:/out" locustio/locust:2.32.4 \
  -f /mnt/locust/locustfile.py --headless --host http://minikube:30080 \
  -u "$users" -r 10 -t "${seconds}s" --csv "/out/$name" --csv-full-history --only-summary --exit-code-on-error 0 2>&1 |
  grep -vE 'KeyboardInterrupt|^$'
wait
kubectl -n hms get hpa,pods

#!/bin/sh
# Records CPU utilisation and replicas every 5 s as CSV. Usage: watch_hpa.sh SECONDS
end=$(( $(date +%s) + $1 ))
echo "time,service,cpu_percent,desired,current"
while [ "$(date +%s)" -lt "$end" ]; do
  t=$(date +%H:%M:%S)
  kubectl -n hms get hpa -o jsonpath='{range .items[*]}{.metadata.name},{.status.currentMetrics[0].resource.current.averageUtilization},{.status.desiredReplicas},{.status.currentReplicas}{"\n"}{end}' | sed "s/^/$t,/"
  sleep 5
done

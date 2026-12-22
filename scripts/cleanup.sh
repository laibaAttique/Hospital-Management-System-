#!/bin/sh
# Removes everything this project deployed. Deleting the database volume is intended.
set -u
kubectl delete namespace hms monitoring --ignore-not-found
kubectl delete pv hms-mysql-pv --ignore-not-found
kubectl delete clusterrole,clusterrolebinding hms-prometheus hms-kube-state-metrics --ignore-not-found

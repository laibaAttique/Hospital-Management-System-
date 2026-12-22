#!/bin/sh
# Removes everything this project deployed. Deleting the database volume is intended.
set -u
kubectl delete namespace hms monitoring --ignore-not-found
kubectl delete pv hms-mysql-pv --ignore-not-found
kubectl delete clusterrole,clusterrolebinding hms-prometheus hms-kube-state-metrics --ignore-not-found
# The volume keeps its files when the PersistentVolume is deleted. A leftover database would also keep its
# old password, so the next deployment could not log in.
MSYS_NO_PATHCONV=1 minikube ssh -- sudo rm -rf /data/hms-mysql

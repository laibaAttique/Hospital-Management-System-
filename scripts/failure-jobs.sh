#!/bin/sh
# Copies the hms-pipeline job once for each failure-test branch. Run with sudo, then reload Jenkins.
set -eu
cd /var/lib/jenkins/jobs
for s in build unit selenium; do
  mkdir -p "fail-$s"
  sed "s,devops-lab-final,fail-$s," hms-pipeline/config.xml > "fail-$s/config.xml"
  chown -R jenkins:jenkins "fail-$s"
  grep -o "[*]/fail-$s" "fail-$s/config.xml"
done
echo JOBS=ok

#!/bin/bash
# EC2 user data: installs Docker, Jenkins, kubectl and Minikube on Ubuntu 24.04.
set -eux
export DEBIAN_FRONTEND=noninteractive
curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key -o /etc/apt/keyrings/jenkins.asc
echo "deb [signed-by=/etc/apt/keyrings/jenkins.asc] https://pkg.jenkins.io/debian-stable binary/" > /etc/apt/sources.list.d/jenkins.list
apt-get update
apt-get install -y fontconfig openjdk-21-jre-headless git docker.io docker-buildx docker-compose-v2
apt-get install -y jenkins
snap install kubectl --classic
curl -fsSLo /usr/local/bin/minikube https://github.com/kubernetes/minikube/releases/download/v1.39.0/minikube-linux-amd64
chmod +x /usr/local/bin/minikube
usermod -aG docker jenkins
systemctl enable --now docker
systemctl restart jenkins
touch /var/log/hms-setup-done

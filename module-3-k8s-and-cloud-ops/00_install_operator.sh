#!/usr/bin/env bash
set -euo pipefail

kubectl create namespace clickhouse --dry-run=client -o yaml | kubectl apply -f -

helm repo add altinity https://docs.altinity.com/clickhouse-operator/
helm repo update

helm upgrade --install clickhouse-operator altinity/altinity-clickhouse-operator \
  --namespace clickhouse \
  --wait

kubectl get pods -n clickhouse

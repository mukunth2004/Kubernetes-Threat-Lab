#!/usr/bin/env bash
set -euo pipefail

CALICO=v3.33.0
BASE=https://raw.githubusercontent.com/projectcalico/calico/$CALICO/manifests

kind create cluster --config kind-config.yaml

kubectl create -f $BASE/v3_projectcalico_org.yaml
kubectl create -f $BASE/tigera-operator.yaml
kubectl rollout status deployment/tigera-operator -n tigera-operator --timeout=180s

until kubectl apply -f custom-resources.yaml; do sleep 5; done

kubectl wait --for=condition=Ready nodes --all --timeout=600s
kubectl get pods -A
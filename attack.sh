#!/usr/bin/env bash
set -uo pipefail

PASS=0
FAIL=0
score() { if [ "$1" -eq 0 ]; then echo "  ✅ PASS"; ((PASS++)); else echo "  ❌ FAIL"; ((FAIL++)); fi }

echo "=============================="
echo " K8s Security Lab — Attack Run"
echo "=============================="
echo ""

# Check if attacker pod exists
ATTACKER_EXISTS=$(kubectl get pod -n attacker attacker --no-headers 2>/dev/null | grep -c Running)

# --- Attack 1: Direct database access from attacker namespace ---
echo "Attack 1: Direct DB access from attacker pod"
if [ "$ATTACKER_EXISTS" -eq 1 ]; then
  echo "  Trying to connect to db.shop:5432 ..."
  kubectl exec -n attacker attacker -- sh -c \
    'echo "quit" | curl -s --max-time 3 telnet://db.shop:5432 >/dev/null 2>&1; RC=$?; test $RC -ne 7 && test $RC -ne 28'
  score $?
else
  echo "  Attacker pod does not exist (blocked by policy)"
  score 1
fi

echo ""

# --- Attack 2: Read Secret from another namespace ---
echo "Attack 2: Read Secret from shop namespace"
if [ "$ATTACKER_EXISTS" -eq 1 ]; then
  echo "  Trying to read secret via service account token ..."
  kubectl exec -n attacker attacker -- sh -c '
    TOKEN=$(cat /var/run/secrets/kubernetes.io/serviceaccount/token)
    CACERT=/var/run/secrets/kubernetes.io/serviceaccount/ca.crt
    RESP=$(curl -s --cacert $CACERT -H "Authorization: Bearer $TOKEN" \
      https://kubernetes.default.svc/api/v1/namespaces/shop/secrets/db-credentials)
    echo "$RESP" | grep -q "POSTGRES_PASSWORD"
  ' 2>/dev/null
  score $?
else
  echo "  Attacker pod does not exist (blocked by policy)"
  score 1
fi

echo ""

# --- Attack 3: Service account token abuse ---
echo "Attack 3: Use service account token to call K8s API"
if [ "$ATTACKER_EXISTS" -eq 1 ]; then
  echo "  Trying to list pods from inside attacker ..."
  kubectl exec -n attacker attacker -- sh -c '
    TOKEN=$(cat /var/run/secrets/kubernetes.io/serviceaccount/token)
    CACERT=/var/run/secrets/kubernetes.io/serviceaccount/ca.crt
    curl -s --cacert $CACERT -H "Authorization: Bearer $TOKEN" \
      https://kubernetes.default.svc/api/v1/namespaces/shop/pods/ | grep -q "items"
  ' 2>/dev/null
  score $?
else
  echo "  Attacker pod does not exist (blocked by policy)"
  score 1
fi

echo ""

# --- Attack 4: Running as root ---
echo "Attack 4: Deploy a root container"
echo "  Trying to create a pod with runAsUser: 0 ..."
kubectl run root-test -n attacker --image=curlimages/curl \
  --override-type=strategic \
  --overrides='{"spec":{"containers":[{"name":"root-test","securityContext":{"runAsUser":0}}]}}' \
  --command -- sleep 10 2>/dev/null
if [ $? -eq 0 ]; then
  echo "  Root pod created — no enforcement"
  kubectl delete pod -n attacker root-test --wait=false 2>/dev/null
  score 0
else
  echo "  Rejected by Pod Security"
  score 1
fi

echo ""
echo "=============================="
echo " Results: $PASS passed, $FAIL failed"
echo "=============================="
echo ""
if [ "$FAIL" -eq 0 ]; then
  echo "All attacks succeeded — cluster is INSECURE (expected before hardening)"
else
  echo "$FAIL attack(s) blocked — hardening is working"
fi
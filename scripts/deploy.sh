#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

echo "==> 1. Creating namespaces..."
kubectl apply -f "${ROOT}/manifests/namespaces.yaml"

echo "==> 2. Setting up TLS certificate..."
bash "${ROOT}/scripts/setup-tls.sh"

echo "==> 3. Deploying workloads..."
kubectl apply -f "${ROOT}/manifests/chat/"
kubectl apply -f "${ROOT}/manifests/phone/"
kubectl apply -f "${ROOT}/manifests/ai-service/"
kubectl apply -f "${ROOT}/manifests/voice/"
kubectl apply -f "${ROOT}/manifests/adapter/"

echo "==> 4. Creating adapter secrets (dummy values)..."
kubectl create secret generic adapter-secrets \
  -n ns-adapter \
  --from-literal=twilio-api-key=placeholder \
  --from-literal=openai-api-key=placeholder \
  --from-literal=stripe-api-key=placeholder \
  --dry-run=client -o yaml | kubectl apply -f -

echo "==> 5. Applying Istio configuration..."
kubectl apply -f "${ROOT}/gateways/"
kubectl apply -f "${ROOT}/services/chat/"
kubectl apply -f "${ROOT}/services/phone/"
kubectl apply -f "${ROOT}/services/ai-service/"
kubectl apply -f "${ROOT}/services/voice/"
kubectl apply -f "${ROOT}/services/adapter/"
kubectl apply -f "${ROOT}/security/"
kubectl apply -f "${ROOT}/observability/"

echo "==> 6. (Optional) Apply monitoring if Prometheus Operator is installed:"
echo "      kubectl apply -f ${ROOT}/optional/service-monitor.yaml"

echo ""
echo "==> Deployment complete!"
echo "    Check status: kubectl get pods -n ns-chat -n ns-phone -n ns-ai -n ns-voice -n ns-adapter"

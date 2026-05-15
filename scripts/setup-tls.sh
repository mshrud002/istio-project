#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="${NAMESPACE:-istio-system}"
SECRET_NAME="istio-ingress-cert"

echo "==> Generating self-signed TLS certificate..."
openssl req -x509 -sha256 -nodes -days 365 -newkey rsa:2048 \
  -keyout /tmp/istio-ingress-key.pem \
  -out /tmp/istio-ingress-cert.pem \
  -subj "/O=Istio Project/CN=example.com" \
  -addext "subjectAltName=DNS:chat.example.com,DNS:phone.example.com,DNS:api.example.com"

echo "==> Creating secret '${SECRET_NAME}' in namespace '${NAMESPACE}'..."
kubectl create namespace "${NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -
kubectl delete secret "${SECRET_NAME}" -n "${NAMESPACE}" 2>/dev/null || true
kubectl create secret tls "${SECRET_NAME}" \
  -n "${NAMESPACE}" \
  --key=/tmp/istio-ingress-key.pem \
  --cert=/tmp/istio-ingress-cert.pem

echo "==> Cleaning up temp files..."
rm -f /tmp/istio-ingress-key.pem /tmp/istio-ingress-cert.pem

echo "==> Done! TLS secret '${SECRET_NAME}' created in '${NAMESPACE}'."

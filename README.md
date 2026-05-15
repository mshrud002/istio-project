# Istio Service Mesh

Service mesh project managing chat, phone, ai-service, voice, and adapter services on Kubernetes with Istio.

## Architecture

```mermaid
graph TB
    subgraph ingress["Ingress Gateway"]
        GW[istio-ingressgateway]
    end

    subgraph chat["Namespace: ns-chat"]
        C1[chat-service v1] --> C2[chat-service v2]
    end

    subgraph phone["Namespace: ns-phone"]
        P[phone-service]
    end

    subgraph ai["Namespace: ns-ai"]
        AI[ai-service] --> AI_S[ai-service-shadow<br/>mirror 5%]
    end

    subgraph voice["Namespace: ns-voice"]
        V[voice-service]
    end

    subgraph adapter["Namespace: ns-adapter"]
        A[adapter-service]
    end

    subgraph external["External"]
        TW[Twilio]
        OAI[OpenAI]
        ST[Stripe]
    end

    GW -->|chat.example.com| C1
    GW -->|phone.example.com| P
    GW -->|api.example.com| C1
    C1 --> AI
    C1 --> V
    P --> AI
    P --> V
    A --> TW
    A --> OAI
    A --> ST

    style ingress fill:#4a90d9,color:#fff
    style chat fill:#50b86c,color:#fff
    style phone fill:#50b86c,color:#fff
    style ai fill:#50b86c,color:#fff
    style voice fill:#50b86c,color:#fff
    style adapter fill:#50b86c,color:#fff
    style external fill:#e85d5d,color:#fff
```

## Request Flow

```mermaid
sequenceDiagram
    actor User
    participant GW as Ingress Gateway
    participant Auth as JWT Auth
    participant Chat as chat-service
    participant AI as ai-service
    participant Voice as voice-service
    participant Adapter as adapter-service
    participant Ext as External APIs

    User->>GW: HTTPS request
    GW->>Auth: JWT validation
    Auth-->>GW: OK
    GW->>Chat: route to /api/v1/messages
    Chat->>AI: /api/v1/completions
    Chat->>Voice: /api/v1/tts
    Voice-->>Chat: audio response
    AI-->>Chat: completion result
    Chat-->>GW: response
    GW-->>User: HTTPS response

    Note over GW,Adapter: mTLS enforced between all services

    User->>GW: webhook event
    GW->>Adapter: /api/v1/webhook
    Adapter->>Ext: forward to Twilio/OpenAI/Stripe
    Ext-->>Adapter: result
    Adapter-->>GW: ack
    GW-->>User: 200 OK
```

## Traffic Policies

```mermaid
graph LR
    subgraph routing["Routing Rules"]
        C1[chat-service v1<br/>90%]
        C2[chat-service v2<br/>10%]
    end

    subgraph features["Istio Features"]
        LB[Consistent Hash<br/>Session Stickiness]
        CB[Circuit Breaker]
        RT[Retries + Timeouts]
        MIR[Mirroring 5%]
        FI[Fault Injection<br/>0.1% on voice]
    end

    routing --> LB
    routing --> CB
    routing --> RT
    routing --> MIR
    routing --> FI

    style routing fill:#7b68ee,color:#fff
    style features fill:#2e8b57,color:#fff
```

## Services

| Service | Port | Replicas | Image | Features |
|---------|------|----------|-------|----------|
| chat-service v1 | 8080 | 3 | hello-app:1.0 | Session stickiness, 90% traffic |
| chat-service v2 | 8080 | 1 | hello-app:2.0 | 10% canary |
| phone-service | 8080 | 3 | hello-app:1.0 | LEAST_CONN LB |
| ai-service | 8080 | 5 | hello-app:1.0 | Circuit breaker, traffic mirror |
| ai-service-shadow | 8080 | 1 | hello-app:2.0 | 5% mirrored traffic |
| voice-service | 8080 | 3 | hello-app:1.0 | Fault injection |
| adapter-service | 8080 | 2 | hello-app:1.0 | External API egress |

## Deploy

```bash
bash scripts/deploy.sh
```

Requires: Kubernetes cluster with Istio installed (`istioctl install --set profile=demo`).

## Directory Layout

```
gateways/          — Ingress gateway configs
services/          — Per-service VirtualService + DestinationRule
manifests/         — Kubernetes Deployment + Service manifests
security/          — mTLS, JWT, authorization policies
observability/     — Telemetry, tracing, access logging
traffic-policies/  — Fault injection, mirroring, timeouts
optional/          — ServiceMonitor (needs prometheus-operator)
scripts/           — setup-tls.sh, deploy.sh
profiles/          — Environment overlays (dev/staging/prod)
```

# hello-client

Multi-service E2E client for cloud-copilot.

The container runs an infinite loop that calls `hello-copilot` through three
paths and logs each result:

- `direct` — Kubernetes Service `hello-copilot:8080`
- `mesh` — serviceMesh Route `hello-copilot-mesh:80` (Cilium Gateway API GAMMA)
- `gateway` — namespace Gateway (`cilium-gateway-default`) with the demo host

It also serves `/healthz` and `/last` on port 8080.

# Kubernetes manifests — Kambista Cloud Challenge

This directory contains the Kubernetes workload definitions for the challenge. These files are source configuration only; they have not been applied to a cluster.

## Workload topology

`Gateway (GKE Gateway API) → Nginx Service → Nginx Deployment → quotes-api Service → quotes-api Deployment → MongoDB Atlas`

MongoDB is external to the cluster by design. The application receives `MONGO_URI` from a Kubernetes Secret named `quotes-api-secrets`, key `MONGO_URI`. The secret value must be provisioned from Google Secret Manager through the approved secret-delivery mechanism. Never commit a Secret manifest containing credentials.

## Included resources

- Namespace `quotes` with Pod Security Admission set to restricted.
- `quotes-api` Deployment with two replicas, rolling update, resource requests/limits, security context, startup/readiness/liveness probes and zone topology spreading.
- `quotes-api` ClusterIP Service.
- CPU-based HorizontalPodAutoscaler (2–5 replicas, 70% target).
- Nginx unprivileged Deployment with two replicas, ConfigMap-based reverse-proxy configuration, health endpoint and ClusterIP Service.
- Gateway API Gateway and HTTPRoute for the GKE global external managed GatewayClass.

## Image

Kustomize rewrites the local image reference to:

`us-central1-docker.pkg.dev/manlab02/kambista-challenge/quotes-api:REPLACE_WITH_COMMIT_SHA`

Replace the tag with an immutable image tag produced by CI/CD before deployment. The Artifact Registry repository must exist first.

## Probes

The application contract documents `/health` for liveness and `/ready` for readiness. The startup probe uses a TCP socket so a slow MongoDB connection does not prevent the Node process from completing startup.

Note: the current `/health` implementation returns HTTP 503 when MongoDB is disconnected. Kubernetes will therefore restart the container after repeated liveness failures during a sustained MongoDB outage. This follows the challenge's supplied app contract; if avoiding restarts during database outages is preferred, change the application health contract in a separately reviewed code change.

Nginx exposes `/healthz` locally and forwards all other paths to `quotes-api:3000`.

## Secret prerequisite

Before creating the Deployment, provision a Secret named `quotes-api-secrets` in namespace `quotes` with key `MONGO_URI`. Its value must be sourced securely from Secret Manager and must point to the approved MongoDB Atlas private endpoint. No secret value is stored in this repository.

## Gateway and cost warning

Applying `gateway.yaml` causes GKE Gateway to provision Google Cloud load-balancing resources and can incur charges. The manifest currently defines HTTP only. HTTPS, managed certificate configuration, DNS and domain ownership must be completed before public production exposure. Do not apply this manifest until the Terraform infrastructure, budget controls, certificate strategy and estimated costs have been reviewed and explicitly approved.

## Validation

From the repository root, after installing a Kubernetes schema validator or obtaining a target GKE cluster:

```bash
kubectl kustomize k8s/base
kubectl apply --dry-run=client -k k8s/base
```

A client-side dry run does not prove that the target GKE cluster supports the GatewayClass or has all required APIs enabled. Validate against the target cluster before applying.

No resources have been deployed by adding these manifests.

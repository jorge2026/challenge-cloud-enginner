# Kubernetes manifests — quotes-api

This directory contains Kubernetes workload definitions. These files are source configuration only; they have not been applied to a cluster.

## Workload topology

`Gateway (GKE Gateway API) → Cloud Armor policy → Nginx Service → Nginx Deployment → quotes-api Service → quotes-api Deployment → MongoDB Atlas`

MongoDB is external to the cluster by design. The application receives its MongoDB URI from Google Secret Manager through the GKE Secret Manager add-on and a SecretProviderClass. The CSI volume mounts the secret as a read-only file at `/var/run/secrets/mongodb/MONGO_URI`. No Kubernetes Secret containing the URI is created by these manifests.

## Included resources

- Namespace `quotes` with Pod Security Admission set to restricted.
- `quotes-api` Deployment with two replicas, rolling update, resource requests/limits, security context, startup/readiness/liveness probes and zone topology spreading.
- `quotes-api` ClusterIP Service.
- CPU-based HorizontalPodAutoscaler (2–5 replicas, 70% target).
- Nginx unprivileged Deployment with two replicas, NGINX configuration from the versioned file `k8s/base/nginx.conf`, generated into a ConfigMap by Kustomize, health endpoint and ClusterIP Service.
- Gateway API Gateway and HTTPRoute for the GKE global external managed GatewayClass.
- GCPBackendPolicy `backend-security-002` attaching Cloud Armor policy `armor002` to the `nginx` Service backend.
- SecretProviderClass `quotes-api-secrets` for the GKE Secret Manager CSI integration.

## Image

Kustomize rewrites the local image reference to:

`us-central1-docker.pkg.dev/manlab01/registry002/quotes-api:REPLACE_WITH_COMMIT_SHA`

Replace the tag with an immutable image tag produced by CI/CD before deployment. The Artifact Registry repository `registry002` must exist first.

## Probes

The application contract documents `/health` for liveness and `/ready` for readiness. The startup probe uses a TCP socket so a slow MongoDB connection does not prevent the Node process from completing startup.

Note: the current `/health` implementation returns HTTP 503 when MongoDB is disconnected. Kubernetes uses the TCP startup/liveness probe and the `/ready` HTTP readiness probe, so a database outage does not by itself trigger liveness restarts.

Nginx exposes `/healthz` locally and forwards all other paths to `quotes-api:3000`.

## Secret prerequisite

Before creating the Deployment, create a Secret Manager version in project `manlab01`, secret ID `secret002`. The SecretProviderClass reads the latest version and mounts it as the file `MONGO_URI` in the quotes-api container. The Terraform identity module grants the GKE workload principal access to this one secret.

Never commit the secret value or place it in Terraform variables, Kubernetes manifests, GitHub Actions logs or shell command arguments.

## Gateway and cost warning

Applying `gateway.yaml` causes GKE Gateway to provision Google Cloud load-balancing resources and can incur charges. The manifest configures HTTP→HTTPS redirect and an HTTPS listener using the Google-managed certificate `cert002` and global static IP `ip002`. The separate `backend-security-policy.yaml` manifest attaches the Terraform-managed Cloud Armor policy `armor002` to the Nginx backend Service. Wait until the Gateway is PROGRAMMED and the certificate is ACTIVE before publishing the URL.

## Validation

From the repository root:

~~~bash
kubectl kustomize k8s/base
kubectl apply --dry-run=client -k k8s/base
~~~

A client-side dry run does not prove that the target GKE cluster supports the GatewayClass or has all required APIs enabled. Validate against the target cluster before applying.

After deployment, verify that `GCPBackendPolicy/backend-security-002` reports `Attached=True`; the policy must exist in GCP before this manifest is applied.

No resources have been deployed by adding these manifests.

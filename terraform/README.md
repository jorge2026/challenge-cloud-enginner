# Terraform — Cloud Platform

Terraform root configuration for a dedicated application environment. This repository contains infrastructure definitions only; adding these resources to Terraform does not provision them.

## Current scope

The root module composes six modules:

- networking: custom-mode VPC `vpc002`, regional subnet `subnet002`, secondary ranges for Pods and Services, Private Google Access, Cloud Router `router002`, Cloud NAT `nat002`, and a reserved internal address `psc002-ip` for the MongoDB Atlas PSC consumer endpoint. The PSC forwarding rule `psc002-endpoint` remains disabled until Atlas supplies its GCP service attachment URI.
- gke-autopilot: regional GKE Autopilot cluster `gke002`, private nodes, VPC-native IP allocation, Workload Identity, Gateway API and the managed Secret Manager add-on. Monitoring components are explicitly enabled for Autopilot and the dashboard. GKE deletion protection is enabled by default; disable it only for an approved teardown.
- artifact-registry: regional private Docker repository `registry002` for quotes-api, with writer access scoped to the CI service account.
- identity-security: Secret Manager secret metadata `secret002` and workload access, GitHub OIDC Workload Identity Federation, and restricted deployer service account `sa-deployer002`.
- monitoring: Cloud Monitoring dashboard for CPU, memory and container restarts, an alert policy for repeated restarts in the quotes namespace, and an email notification channel `email-alerts002` whose recipient is supplied through the ignored local variable `notification_email`. Verify the channel if Google requests it.
- billing: optional project-scoped budget `budget002`, disabled by default until the billing currency is confirmed. When enabled, 50%, 80%, 90% and 100% thresholds use the Monitoring email channel.
- public-edge: global static IPv4 address `ip002`, Google-managed Compute Engine SSL certificate `cert002`, and global Cloud Armor backend security policy `armor002` for the GKE external Gateway.

## Repository layout

~~~text
terraform/
├── versions.tf
├── providers.tf
├── main.tf
├── variables.tf
├── outputs.tf
├── terraform.tfvars.example
└── modules/
    ├── networking/
    ├── gke-autopilot/
    ├── artifact-registry/
    ├── identity-security/
    ├── monitoring/
    └── public-edge/
~~~

## Naming convention

Cloud resources use neutral sequential identifiers. Do not include customer, assessment or product names in GCP resource IDs, labels or descriptions. Existing resource `vpc001` is not managed by this configuration.

## Required inputs and CIDR approval

The three subnet CIDRs and the GKE control-plane /28 are required inputs. Values in terraform.tfvars.example were checked against the inventoried ranges of vpc001 and its Private Services Access range. They must still be checked against corporate networks and any VPN, Interconnect or future peering routes before apply.

The GKE control-plane range must be a unique valid /28. Never commit terraform.tfvars.

## Secret Manager and GKE workload identity

Terraform creates the Secret Manager secret container `secret002`, but intentionally does not create a secret version or store the MongoDB URI in state.

The GKE Secret Manager add-on is enabled. Kubernetes ServiceAccount `quotes/quotes-api` uses GKE Workload Identity and receives `roles/secretmanager.secretAccessor` on this one secret only. The SecretProviderClass mounts the latest version as a read-only file at `/var/run/secrets/mongodb/MONGO_URI`. The Node.js API reads the URI from this file using `MONGO_URI_FILE`.

The identity-security module explicitly depends on the GKE module. GKE must create its project Workload Identity pool before Terraform grants the Kubernetes principal access to Secret Manager.

After infrastructure is provisioned, an authorized operator must add the MongoDB URI as a Secret Manager version using a protected local file. Do not put the URI in Terraform variables, GitHub repository files, shell command arguments, or Kubernetes manifests.

## GitHub Actions federation

The identity-security module creates Workload Identity Pool `wif-pool002` and provider `wif-provider002`, which trust only:

- Repository: jorge2026/challenge-cloud-enginner
- Owner immutable ID: 106209826
- Branch: feature/kambista-platform

The deployer service account `sa-deployer002` receives `roles/container.developer` at project scope and `roles/artifactregistry.writer` only on repository `registry002`. No service-account key is created.

The workflow validates and builds the app on pushes to the configured branch. Publishing and deployment are gated by repository variable `DEPLOY_ENABLED=true`. Set this variable only after infrastructure, WIF, Artifact Registry, Secret Manager, PSC and GKE are ready. Set `PUBLIC_URL` to the verified HTTPS URL to enable the public smoke test.

## Network and GKE design

- GKE Autopilot is regional in us-central1.
- Worker nodes use private IP addresses; the Kubernetes control-plane endpoint remains reachable through its public endpoint. Restrict administrative access through IAM and authorized access procedures before deployment.
- Cloud NAT provides outbound connectivity for private workloads. It is billable and independent of PSC; private Atlas traffic uses the PSC endpoint, not NAT.
- VPC Flow Logs are enabled with one-minute aggregation, 50% sampling and metadata excluded. Review ingestion volume and costs after deployment.
- Gateway API is enabled on the cluster. The GatewayClass `gke-l7-global-external-managed` provisions the Google Cloud external Application Load Balancer. Cloud Armor policy `armor002` is attached to the `nginx` Service backend through the Kubernetes `GCPBackendPolicy` manifest `backend-security-002`.
- Terraform reserves global address `ip002`, creates Google-managed certificate `cert002`, and provisions global Cloud Armor policy `armor002`. The Gateway manifest references the address and certificate; `GCPBackendPolicy` attaches Cloud Armor to the Nginx backend. HTTP is redirected to HTTPS.
- Cloud Armor uses one global backend security policy with OWASP CRS 4.22 SQL injection and XSS rules at sensitivity 1, returning HTTP 403 on a match. The default rule allows traffic not matched by the WAF rule. Review Cloud Armor request logs and tune exclusions if legitimate traffic is flagged. Adaptive Protection, bot management and other optional advanced features are not configured. Review the Cloud Armor pricing model and actual request volume before production traffic.
- Wait for the certificate to become ACTIVE and Gateway to become PROGRAMMED before publishing the URL.
- MongoDB Atlas itself is not provisioned by Terraform. The selected design requires the Atlas cluster in GCP us-central1 (or a compatible region) and a GCP PSC service attachment. An AWS-only Atlas endpoint cannot supply the GCP service attachment for this design.
- The reserved PSC endpoint address is created in subnet002. The forwarding rule is conditional: with `psc_service_attachment = null`, Terraform does not create the PSC connection. DNS/private hostname configuration and Atlas connection-string validation remain separate tasks.

## Monitoring

The monitoring module provisions a Cloud Monitoring dashboard with CPU, memory and restart charts, an alert policy for repeated container restarts in namespace quotes, and an email notification channel `email-alerts002` whose recipient is supplied through the ignored local variable `notification_email`. These resources do not produce workload time series until GKE workloads are deployed and emitting metrics. Complete email verification if required and test delivery before calling alerting operational.

The root module also contains an optional project-scoped Billing Budget. It remains disabled by default. To enable it, first confirm the billing currency, then set `enable_project_budget=true`, `billing_account_id`, `billing_currency_code` and `monthly_budget_amount_units` in the ignored local `terraform.tfvars`. The intended target is S/ 450 per month (S/ 15/day); use `450` only if the billing currency is PEN. The budget sends 50%, 80%, 90% and 100% threshold notifications through `email-alerts002`.

## Prerequisites

- Terraform CLI compatible with versions.tf.
- Google Cloud CLI authenticated with Application Default Credentials.
- Permissions to create the declared resources.
- Required Google APIs enabled, including Compute Engine, Kubernetes Engine, Artifact Registry, IAM, IAM Credentials, Secret Manager, Logging and Monitoring.

## Local validation

~~~bash
terraform init -backend=false
terraform fmt -check -recursive
terraform validate
~~~

From the repository root, render Kubernetes manifests:

~~~bash
kubectl kustomize k8s/base
~~~

These commands validate local configuration and render manifests; they do not create cloud resources. After deployment, verify the GCPBackendPolicy attachment with `kubectl describe gcpbackendpolicy backend-security-002 -n quotes` and inspect its `Attached` condition.

## State management

A remote GCS backend is not configured yet. Local state must remain outside version control. A dedicated state bucket and its cost/security implications require separate approval before adoption.

## Cost and safety controls

- Target project defaults to manlab01; verify it before every operation.
- Cloud NAT, GKE Autopilot, external Gateway/Load Balancer, global IP, managed certificate, PSC, Artifact Registry storage, Secret Manager operations, dashboards, alerting and logs can incur charges.
- Confirm billing access, remaining credits and a cost estimate before provisioning.
- No pre-existing resources are imported, modified or deleted.
- Never run terraform apply or terraform destroy without reviewing the complete plan and receiving explicit approval.

This configuration is code only; it does not mean resources have been created.

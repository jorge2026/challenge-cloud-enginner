# MongoDB Atlas PSC — Cluster01

## Estado comprobado

- Atlas project: `challenge`
- Atlas project ID: `6b0c715847499b6d2a7394f4`
- Cluster: `Cluster01`
- Tier: Dedicated M10
- Provider/region: GCP / `CENTRAL_US` (Iowa, equivalent to GCP `us-central1`)
- MongoDB version: 9.0.7
- Paused: no
- Atlas cluster state at latest inspection: `IDLE`
- Atlas GCP service attachment URI supplied:
  `projects/p-mqfn0qumkvd4sdrlmpoxea2i/regions/us-central1/serviceAttachments/sa-us-central1-6b0c715847499b6d2a7394f4`
- GCP consumer forwarding rule `psc002-endpoint` is deployed in `manlab01` with reserved IP `10.40.0.2`.
- Atlas endpoint service ID: `6b0d1e01bddb1091308a82e5`.
- A remote administrative connection succeeded.
- The Atlas project currently has an IP access-list entry for the operator's public IP. The application should use PSC, not this public-IP entry.

## Target

Connect GKE workloads in the standalone VPC `vpc002` in GCP project `manlab01`, region `us-central1`, to Cluster01 using GCP Private Service Connect with **port mapping enabled**.

The cluster is M10, which meets Atlas's minimum tier for private endpoints. Port mapping reduces the design to one service attachment and one consumer forwarding rule for the regional endpoint.

Official references:
- https://www.mongodb.com/docs/atlas/security-private-endpoint/?cloud-provider=gcp
- https://www.mongodb.com/docs/atlas/security-cluster-private-endpoint/
- https://www.mongodb.com/docs/atlas/security-manage-private-endpoint/

## 1. Atlas endpoint service supplied

The Atlas GCP service attachment URI has been provided:

```text
projects/p-mqfn0qumkvd4sdrlmpoxea2i/regions/us-central1/serviceAttachments/sa-us-central1-6b0c715847499b6d2a7394f4
```

In Atlas project `challenge` and cluster `Cluster01`, verify that this endpoint service was created in **GCP / CENTRAL_US** with **PSC port mapping enabled** (`portMappingEnabled=true`). The URI alone does not prove that port mapping is enabled.

Do not create a duplicate Atlas endpoint service. Do not create an AWS PrivateLink endpoint, and do not disable or replace the existing cluster.

## 2. Configure Terraform inputs

The networking module reserves regional internal address `psc002-ip` with purpose `GCE_ENDPOINT` and creates forwarding rule `psc002-endpoint` using the supplied Atlas service attachment. Terraform also exposes the PSC connection status and ID.

Keep the attachment URI out of Git. Add it only to the local, ignored file `terraform/terraform.tfvars`:

~~~hcl
project_id = "manlab01"
region = "us-central1"

network_name = "vpc002"
subnetwork_name = "subnet002"
router_name = "router002"
nat_name = "nat002"

primary_ipv4_cidr = "10.40.0.0/20"
pods_ipv4_cidr = "10.48.0.0/18"
services_ipv4_cidr = "10.44.0.0/20"

cluster_name = "gke002"
master_ipv4_cidr = "172.16.0.0/28"

psc_service_attachment = "projects/p-mqfn0qumkvd4sdrlmpoxea2i/regions/us-central1/serviceAttachments/sa-us-central1-6b0c715847499b6d2a7394f4"
~~~

The target project already has VPC `vpc001` in `us-east1`, with subnet ranges `10.37.0.0/24`, `10.37.2.0/24`, `10.37.3.0/24`, and `10.37.1.0/24` reserved for VPC Peering. The proposed ranges do not overlap these inventoried ranges. Confirm corporate, VPN, Interconnect and future peering routes before approval.

## 3. Review and create the GCP resources

From the repository root:

~~~bash
gcloud config set project manlab01
gcloud config get-value project

terraform -chdir=terraform init -backend=false
terraform -chdir=terraform fmt -check -recursive
terraform -chdir=terraform validate
terraform -chdir=terraform plan -var-file=terraform.tfvars -out=infra.tfplan
terraform -chdir=terraform show infra.tfplan
~~~

Check that every resource targets `manlab01`. The plan must not create, update or delete resources in other projects or modify the existing `vpc001`. If the plan is correct and the budget is approved, apply the saved plan:

~~~bash
terraform -chdir=terraform apply infra.tfplan
~~~

Do not run `terraform destroy` during the review period.

## 4. Verify the consumer endpoint

~~~bash
gcloud compute forwarding-rules list --project=manlab01 --regions=us-central1
gcloud compute addresses describe psc002-ip --region=us-central1 --project=manlab01
terraform -chdir=terraform output atlas_psc_endpoint_ip
terraform -chdir=terraform output atlas_psc_forwarding_rule_name
terraform -chdir=terraform output atlas_psc_connection_status
terraform -chdir=terraform output atlas_psc_connection_id
~~~

Verified: forwarding rule `psc002-endpoint` exists at `10.40.0.2`; GCP reports PSC connection ID `142106629610405890` and status `ACCEPTED`.

## 5. Register the consumer endpoint in Atlas

Creating the GCP forwarding rule is not the final Atlas handshake. Register the consumer endpoint interface with Atlas using the forwarding rule name and reserved private IP.

First, inspect the Atlas private endpoint inventory and identify the **endpointServiceId** for the supplied CENTRAL_US service attachment. This is a separate Atlas identifier; do not assume it is the Atlas project ID or the GCP service attachment URI.

```bash
atlas privateEndpoints gcp list --projectId 6b0c715847499b6d2a7394f4 --output json\n\nVerified matching Atlas endpoint service ID: `6b0d1e01bddb1091308a82e5` (region `CENTRAL_US`, status `AVAILABLE`).
```

After identifying the matching `endpointServiceId`, register the GCP endpoint. The endpoint group name below is a stable label for this port-mapped endpoint:

```bash
ATLAS_ENDPOINT_SERVICE_ID="6b0d1e01bddb1091308a82e5"
ATLAS_ENDPOINT_GROUP="psc002-endpoint"
PSC_IP="$(terraform -chdir=terraform output -raw atlas_psc_endpoint_ip)"

atlas privateEndpoints gcp interfaces create "$ATLAS_ENDPOINT_GROUP" \
  --endpointServiceId "$ATLAS_ENDPOINT_SERVICE_ID" \
  --gcpProjectId manlab01 \
  --endpoint "psc002-endpoint@$PSC_IP" \
  --projectId 6b0c715847499b6d2a7394f4
```

The interface registration was completed. Atlas reports endpoint group `psc002-endpoint` as `AVAILABLE`, with endpoint `psc002-endpoint` at `10.40.0.2` also `AVAILABLE`.

## 6. Verify the PSC connection

```bash
terraform -chdir=terraform output atlas_psc_connection_status
terraform -chdir=terraform output atlas_psc_connection_id
atlas privateEndpoints gcp interfaces describe "$ATLAS_ENDPOINT_GROUP" \
  --endpointServiceId "$ATLAS_ENDPOINT_SERVICE_ID" \
  --projectId 6b0c715847499b6d2a7394f4
```

**Verified:** GCP PSC connection is `ACCEPTED` (connection ID `142106629610405890`) and Atlas endpoint group/interface are both `AVAILABLE`. The Atlas cluster was re-inspected and is `IDLE`. The remaining work is to obtain the private endpoint-aware SRV URI from Atlas, store it in Secret Manager, and test DNS/TCP/MongoDB access from GKE.

## 7. Get the private connection string

After Atlas accepts the endpoint:

1. In Atlas, open **Cluster01** → **Connect**.
2. Select **Private Endpoint** and choose the new GCP endpoint.
3. Copy the Atlas-generated **private endpoint-aware SRV connection string**.
4. Confirm the hostname uses the PSC form generated by Atlas.

Do not use the standard public connection string for the GKE workload.

## 8. Create a least-privilege application user

Create a dedicated database user for the application. Grant only `readWrite` on database `quotes`; do not use the existing `atlasAdmin` user from the application.

Use Atlas to generate a strong password. Put the private endpoint-aware URI with that user's credentials into a protected local file, then upload the file as a Secret Manager version:

~~~bash
umask 077
# Create /tmp/quotes-mongo-uri.txt using a secure editor.
gcloud secrets versions add secret002 \
  --project=manlab01 \
  --data-file=/tmp/quotes-mongo-uri.txt
rm -f /tmp/quotes-mongo-uri.txt
~~~

Never paste the URI/password into Git, Terraform variables, Kubernetes YAML, GitHub Actions logs or chat. Terraform creates the Secret Manager container and grants the GKE workload identity access to that secret.

## 9. Test from GKE

After GKE is provisioned, Secret Manager contains the URI, and the API is deployed:

~~~bash
kubectl get pods -n quotes
kubectl logs -n quotes deployment/quotes-api --tail=100
kubectl get secretproviderclass -n quotes
kubectl get events -n quotes --sort-by=.lastTimestamp
~~~

The app's `/health` endpoint must report MongoDB connected and return HTTP 200. Then verify:

~~~bash
PUBLIC_URL="https://$(terraform -chdir=terraform output -raw gateway_hostname)"
curl --fail --show-error "$PUBLIC_URL/health"
curl --fail --show-error "$PUBLIC_URL/quotes"
~~~

For PSC port mapping, permit outbound TCP ports 1024–65535 to the PSC endpoint IP if the VPC uses restrictive egress firewall rules. Do not narrow the port range based on a one-time DNS response.

## Rollback / safety

- Do not change the existing Atlas cluster tier, region, or data.
- Do not remove any existing Atlas access-list entry as part of this setup.
- Do not modify existing VPC `vpc001`, its subnets, routes, Cloud Router, NAT, peering range or in-use public IP addresses.
- Terraform resources are scoped to `manlab01`; review the plan before every apply or destroy.
- Do not destroy the environment until the review window has completed and cleanup is explicitly approved.

# Permisos previos de despliegue — manlab02

El usuario que ejecuta Terraform debe tener permisos para crear recursos y para administrar las vinculaciones IAM que declara el código. La consulta anterior mostró `roles/editor` para el usuario en `manlab02`; Editor no permite modificar la política IAM del proyecto.

## 1. Comprobar permisos efectivos

Ejecutar:

~~~bash
gcloud config set project manlab02
gcloud projects test-iam-permissions manlab02 \
  --permissions=resourcemanager.projects.setIamPolicy,iam.workloadIdentityPools.create,iam.workloadIdentityPoolProviders.create,iam.serviceAccounts.create,iam.serviceAccounts.setIamPolicy,secretmanager.secrets.setIamPolicy,artifactregistry.repositories.setIamPolicy,compute.networks.create,compute.subnetworks.create,compute.forwardingRules.create,compute.addresses.create,compute.routers.create,compute.routers.update,container.clusters.create,monitoring.dashboards.create,monitoring.alertPolicies.create
~~~

La salida lista únicamente los permisos efectivos. Si faltan permisos IAM, no ejecutar `terraform apply`: el despliegue podría crear infraestructura facturable y fallar a mitad del módulo de identidad.

## 2. Roles que debe evaluar el administrador

Concederlos solo en el proyecto `manlab02`, nunca en `manlab03`, y preferir roles temporales o personalizados:

| Función Terraform | Rol predefinido a evaluar |
|---|---|
| Crear VPC, subnet, Cloud Router/NAT y PSC | `roles/compute.networkAdmin` |
| Crear/actualizar bindings IAM del proyecto | `roles/resourcemanager.projectIamAdmin` |
| Crear Workload Identity Pool y provider | `roles/iam.workloadIdentityPoolAdmin` |
| Crear Service Account y su binding IAM | `roles/iam.serviceAccountAdmin` |
| Vincular acceso al secreto de MongoDB | `roles/secretmanager.admin` |
| Crear Artifact Registry y su binding IAM | `roles/artifactregistry.admin` |
| Crear dashboard y alert policy | `roles/monitoring.editor` |

El administrador puede conceder un rol de alcance más estrecho o un rol personalizado si cubre exactamente los permisos probados. No conceder `roles/owner` como solución permanente.

## 3. Comprobar identidad y proyecto

~~~bash
gcloud auth list
gcloud config get-value project
gcloud projects describe manlab02 --format="value(projectId,projectNumber,lifecycleState)"
~~~

El proyecto debe ser `manlab02`. El código Terraform no declara recursos en `manlab03`.

## 4. Después de conceder permisos

Volver a ejecutar la comprobación del punto 1. Solo cuando estén presentes los permisos requeridos, generar el plan Terraform y revisar que todos los recursos estén bajo `manlab02` antes de aplicar.

## Referencias oficiales

- https://cloud.google.com/iam/docs/granting-changing-revoking-access
- https://cloud.google.com/iam/docs/manage-workload-identity-pools-providers
- https://cloud.google.com/secret-manager/docs/manage-access-to-secrets

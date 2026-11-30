# Cloud Engineer Challenge

Implementación del reto Cloud Engineer. El objetivo es desplegar quotes-api en GCP con Terraform, GKE Autopilot, Nginx reverse proxy, MongoDB Atlas, GitHub Actions y observabilidad.

> **Estado actual:** código y diseño en desarrollo. La infraestructura no está desplegada en GCP. No publiques una URL ni afirmes que existen Pods, imágenes, métricas o alertas hasta verificarlos en el entorno real.

## Arquitectura y decisiones

- Diagrama: [docs/arquitectura.md](docs/arquitectura.md)
- Decisiones y trade-offs: [docs/decisiones.md](docs/decisiones.md)
- Runbook operativo: [docs/runbook.md](docs/runbook.md)
- Evidencias requeridas: [docs/evidencia/README.md](docs/evidencia/README.md)
- Diseño de red: [docs/red-y-cidr-propuesta.md](docs/red-y-cidr-propuesta.md)
- Procedimiento Atlas PSC: [docs/atlas-psc.md](docs/atlas-psc.md)
- Permisos de despliegue: [docs/permisos-despliegue.md](docs/permisos-despliegue.md)
- Controles de costos: [docs/finops-y-proteccion.md](docs/finops-y-proteccion.md)

## Stack seleccionado

| Capa | Tecnología |
|---|---|
| Cloud | Google Cloud Platform |
| Proyecto | manlab01 |
| Región | us-central1 |
| Red | VPC dedicada, subnet y Cloud NAT |
| Kubernetes | GKE Autopilot regional, nodos privados |
| API | Node.js 20, Express y Mongoose |
| Proxy | Nginx en Kubernetes |
| Base de datos | MongoDB Atlas, objetivo GCP us-central1 mediante PSC |
| Secretos | Secret Manager + GKE Secret Manager add-on |
| Imágenes | Artifact Registry |
| CI/CD | GitHub Actions + Workload Identity Federation |
| Entrada y WAF | GKE Gateway API, balanceador externo, certificado SSL administrado por Google y Cloud Armor `armor002` (OWASP CRS 4.22 SQLi/XSS) |
| Observabilidad | Cloud Logging, Managed Prometheus, dashboard y alerta de Cloud Monitoring con correo `jrn.01@outlook.com` |

## Convención de nombres

Los recursos nuevos usan identificadores secuenciales y neutrales:

| Recurso | Nombre |
|---|---|
| VPC | `vpc002` |
| Subnet | `subnet002` |
| Cloud Router | `router002` |
| Cloud NAT | `nat002` |
| GKE | `gke002` |
| Artifact Registry | `registry002` |
| PSC | `psc002-ip` / `psc002-endpoint` |
| Workload Identity Pool | `wif-pool002` |
| Service Account | `sa-deployer002` |
| Secret Manager | `secret002` |
| IP pública | `ip002` |
| Certificado | `cert002` |

La VPC preexistente `vpc001` y sus recursos no se reutilizan ni modifican. La nueva VPC `vpc002` es independiente.

## Requisitos previos

- gcloud CLI autenticado con una identidad autorizada en manlab01.
- Terraform CLI compatible con terraform/versions.tf.
- Docker y kubectl.
- Acceso de escritura al repositorio y permisos para configurar variables de GitHub.
- MongoDB Atlas con el clúster existente Cluster01 (M10, GCP CENTRAL_US / Iowa, MongoDB 9.0.7). Falta crear el endpoint service GCP con PSC port mapping y conectar el consumer endpoint.
- Para HTTPS se utiliza un hostname generado con sslip.io a partir de la IP global reservada. La emisión del certificado administrado debe verificarse después de asociarlo al Gateway.

## 1. Validación local

Desde la raíz del repositorio:

~~~bash
gcloud config set project manlab01
gcloud config get-value project

terraform -chdir=terraform init -backend=false
terraform -chdir=terraform fmt -check -recursive
terraform -chdir=terraform validate

kubectl kustomize k8s/base
node --check app/src/index.js
docker build -t quotes-api:local ./app
~~~

Estas comprobaciones no crean recursos en GCP.

## 2. Variables de Terraform

Los CIDR de `terraform/terraform.tfvars.example` están documentados como propuesta y deben contrastarse con las redes corporativas y cualquier conectividad futura antes del apply.

Crea el archivo local:

~~~bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
~~~

Edita `terraform/terraform.tfvars` con los CIDR aprobados y el service attachment de Atlas cuando exista. El archivo está excluido de Git y nunca debe subirse.

Verifica el proyecto objetivo y revisa el plan:

~~~bash
terraform -chdir=terraform plan -var-file=terraform.tfvars
~~~

El plan no debe modificar `vpc001`, sus subredes, rutas, Cloud Router, peering ni direcciones IP existentes.

## 3. Aprovisionamiento

Después de aprobar el plan y el presupuesto:

~~~bash
terraform -chdir=terraform apply -var-file=terraform.tfvars
~~~

Terraform crea `vpc002`, `subnet002`, `router002`, `nat002`, GKE `gke002`, Artifact Registry `registry002`, identidades, `secret002`, dashboard y alerta de Cloud Monitoring, canal de correo `email-alerts002`, IP global `ip002`, certificado `cert002` y política Cloud Armor `armor002`.

MongoDB Atlas no es creado por Terraform. El endpoint service y su service attachment deben configurarse en Atlas y verificarse antes de habilitar el forwarding rule PSC.

Consulta los outputs:

~~~bash
terraform -chdir=terraform output -raw gateway_public_ip
terraform -chdir=terraform output -raw gateway_hostname
terraform -chdir=terraform output -raw gateway_ssl_certificate_name
~~~

Confirma que el certificado esté ACTIVE y el Gateway PROGRAMMED antes de usar HTTPS.

## 4. Configuración de MongoDB

Después de configurar el endpoint PSC y confirmar la conexión privada:

1. Configura el endpoint privado y DNS según el procedimiento de Atlas.
2. Comprueba resolución DNS y conectividad desde un workload de prueba.
3. Crea un usuario de base de datos con permisos mínimos.
4. Carga el URI privado en Secret Manager usando un archivo local protegido.

~~~bash
gcloud secrets versions add secret002 --project=manlab01 --data-file=/ruta/segura/mongo-uri.txt
~~~

No pases el URI como argumento ni lo escribas en el repositorio. El manifiesto SecretProviderClass monta la versión latest como archivo para la API.

## 5. CI/CD

El workflow está en `.github/workflows/deploy.yml`. Valida el código y construye la imagen en cada push a la rama configurada `feature/kambista-platform`. El despliegue queda protegido por la variable `DEPLOY_ENABLED=true`.

Antes de habilitar el despliegue:

- Ejecuta Terraform y verifica los outputs del proveedor WIF y la cuenta de servicio.
- Comprueba que la condición OIDC confía únicamente en este repositorio y rama.
- Comprueba los permisos mínimos de la Service Account.
- Carga el secreto MongoDB y verifica PSC/DNS.
- Configura `PUBLIC_URL` con la URL HTTPS verificada.
- Configura `DEPLOY_ENABLED=true`.

El workflow publica etiquetas sha-<commit> y latest en `registry002` y aplica `k8s/base` mediante Kustomize.

## 6. Acceso al clúster y verificación

~~~bash
gcloud container clusters get-credentials gke002 --region us-central1 --project manlab01

kubectl get pods,svc,ingress -A
kubectl get gateway,httproute -n quotes
kubectl get hpa -n quotes
kubectl rollout status deployment/quotes-api -n quotes
kubectl rollout status deployment/nginx -n quotes
~~~

La solución utiliza Gateway API; verifica también Gateway y HTTPRoute. No declares el servicio listo hasta comprobar que el certificado está activo y curl valida la cadena.

## 7. Pruebas funcionales

~~~bash
PUBLIC_URL="https://$(terraform -chdir=terraform output -raw gateway_hostname)"
curl --fail --show-error "$PUBLIC_URL/health"
curl --fail --show-error "$PUBLIC_URL/quotes"
~~~

No sustituyas la URL por una dirección inventada. Guarda las respuestas reales en `docs/evidencia/`.

## 8. Observabilidad

El módulo de Monitoring crea un dashboard con CPU, memoria y reinicios de contenedores, además de una política de alerta por reinicios en el namespace quotes. Las series solo estarán disponibles cuando GKE y los workloads estén desplegados y emitan telemetría.

Configura un canal de notificación y verifica su recepción. Una política creada sin canal no equivale a una notificación comprobada.

## 9. Destrucción y costos

No destruyas recursos antes de completar la ventana de evaluación de 48 horas y obtener autorización. Después, revisa el plan de destrucción y elimina únicamente recursos administrados por el estado de Terraform.

~~~bash
terraform -chdir=terraform plan -destroy -var-file=terraform.tfvars -var="cluster_deletion_protection=false"
~~~

La protección contra eliminación del clúster está habilitada por defecto. Solo desactívala para un teardown autorizado y después de revisar el plan.

Solo con aprobación explícita:

~~~bash
terraform -chdir=terraform apply -destroy -var-file=terraform.tfvars -var="cluster_deletion_protection=false"
~~~

La arquitectura incluye GKE Autopilot regional, Gateway/Load Balancer, IP global, certificado SSL, Cloud NAT, PSC, Artifact Registry y MongoDB Atlas; varios componentes generan cargos continuos. Revisa costo estimado, créditos y presupuesto antes de provisionar.

## Estado de cumplimiento

El checklist oficial y las evidencias se controlan en [ENTREGABLES.md](ENTREGABLES.md) y [docs/evidencia/README.md](docs/evidencia/README.md). La entrega solo estará completa cuando la URL HTTPS funcione, el pipeline despliegue, la API persista datos en MongoDB, exista dashboard y alerta verificables, se adjunten las evidencias y el servicio permanezca disponible al menos 48 horas después de abrir el PR.

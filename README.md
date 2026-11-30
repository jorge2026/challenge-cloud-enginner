# Kambista Cloud Engineer Challenge

Implementación del reto Cloud Engineer de Kambista. El objetivo es desplegar quotes-api en GCP con Terraform, GKE Autopilot, Nginx reverse proxy, MongoDB Atlas, GitHub Actions y observabilidad.

> **Estado actual:** código y diseño en desarrollo. La infraestructura todavía no está desplegada en GCP. No publiques una URL ni afirmes que existen pods, imágenes, métricas o alertas hasta verificarlo en el entorno real.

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
| Entrada | GKE Gateway API, balanceador externo y certificado SSL administrado por Google |
| Observabilidad | Cloud Logging, Managed Prometheus y Cloud Monitoring |

La arquitectura utilizará una VPC custom-mode independiente nueva en manlab01, región us-central1. El proyecto ya contiene la VPC existente vpc001 en us-east1, con subredes 10.37.0.0/24, 10.37.2.0/24 y 10.37.3.0/24, además del rango reservado 10.37.1.0/24. El challenge no reutilizará ni modificará esa VPC, sus subredes, rutas, Cloud Router ni direcciones IP. Antes de aprobar los CIDR propuestos y aplicar Terraform, se completará la inspección de peerings, Cloud Router/NAT y conectividad híbrida.

## Requisitos previos

- gcloud CLI autenticado con una identidad autorizada en manlab01.
- Terraform CLI compatible con terraform/versions.tf.
- Docker.
- kubectl.
- Acceso de escritura al fork y permisos para configurar variables de repositorio GitHub.
- Cuenta MongoDB Atlas con el clúster existente Cluster01 (M10, GCP CENTRAL_US / Iowa, MongoDB 9.0.7) en el proyecto Atlas challenge. Su elegibilidad para PSC está confirmada por el tier M10; falta crear el endpoint service GCP con port mapping y conectar el consumer endpoint de manlab01.
- Para HTTPS se utiliza un hostname generado con sslip.io a partir de la IP global reservada; no se requiere comprar un dominio propio. La emisión del certificado administrado debe verificarse después de asociarlo al Gateway.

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

Los CIDR del archivo terraform/terraform.tfvars.example son ejemplos provisionales. No los uses hasta aprobar el direccionamiento de la VPC independiente y los rangos de GKE.

Una vez aprobados, crea un archivo local:

~~~bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
~~~

Edita terraform/terraform.tfvars con los CIDR aprobados y el service attachment de Atlas cuando exista. El archivo está excluido de Git y nunca debe subirse.

Verifica que el proyecto objetivo sea manlab01:

~~~bash
terraform -chdir=terraform plan -var-file=terraform.tfvars
~~~

Revisa el plan completo, recursos, IAM y costos. No ejecutes apply ni destroy sin aprobación explícita del responsable del proyecto.

## 3. Aprovisionamiento

Después de aprobar el plan y el presupuesto:

~~~bash
terraform -chdir=terraform apply -var-file=terraform.tfvars
~~~

Terraform crea la VPC dedicada, subnet, Cloud Router/NAT, GKE Autopilot, Artifact Registry, identidades, secretos, recursos de Cloud Monitoring, una IP global para el Gateway y un certificado SSL administrado por Google.

MongoDB Atlas no es creado por Terraform. El clúster Atlas y su Private Service Connect service attachment deben configurarse en Atlas y verificarse antes de habilitar el endpoint PSC en Terraform.

Después del apply, consulta el hostname público previsto:

~~~bash
terraform -chdir=terraform output -raw gateway_public_ip
terraform -chdir=terraform output -raw gateway_hostname
terraform -chdir=terraform output -raw gateway_ssl_certificate_name
~~~

El hostname tiene formato IP.sslip.io. La emisión del certificado puede tardar; confirma que el certificado esté ACTIVE y que el Gateway esté PROGRAMMED antes de usar HTTPS.

## 4. Configuración de MongoDB

Después de desplegar Terraform y crear el clúster Atlas y el endpoint PSC:

1. Configura el endpoint privado y DNS según el procedimiento vigente de Atlas.
2. Comprueba la resolución DNS y conectividad desde un workload de prueba en GKE.
3. Carga el URI privado en Secret Manager usando un archivo local protegido; no lo pases como argumento ni lo escribas en el repositorio.

~~~bash
gcloud secrets versions add quotes-api-mongo-uri   --project=manlab01   --data-file=/ruta/segura/mongo-uri.txt
~~~

El archivo debe contener únicamente el URI de conexión y mantenerse fuera del repositorio. El manifiesto SecretProviderClass lee la versión latest como archivo para la API.

## 5. CI/CD

El workflow está en .github/workflows/deploy.yml. Valida el código y construye la imagen en cada push a feature/kambista-platform. El despliegue queda protegido por la variable de repositorio DEPLOY_ENABLED=true para evitar intentos antes de que existan GKE, Artifact Registry, WIF y el secreto.

Antes de habilitar el despliegue:

- Ejecuta Terraform y verifica los outputs del proveedor WIF y la cuenta de servicio.
- Comprueba que la condición OIDC confía en este repositorio y rama.
- Comprueba que el Service Account tenga solo los permisos necesarios.
- Carga el secreto MongoDB y verifica PSC/DNS.
- Configura la variable de repositorio PUBLIC_URL con https:// seguido del output gateway_hostname, después de verificar el certificado.
- Configura DEPLOY_ENABLED=true.

El workflow publica las etiquetas sha-<commit> y latest en Artifact Registry y aplica k8s/base mediante Kustomize. El smoke test público se ejecuta cuando PUBLIC_URL está configurada.

## 6. Acceso al clúster y verificación

~~~bash
gcloud container clusters get-credentials kambista-gke-autopilot   --region us-central1   --project manlab01

kubectl get pods,svc,ingress -A
kubectl get gateway,httproute -n quotes
kubectl get hpa -n quotes
kubectl rollout status deployment/quotes-api -n quotes
kubectl rollout status deployment/nginx -n quotes
~~~

El proyecto utiliza Gateway API; por ello, además del comando de evidencia solicitado, verifica Gateway y HTTPRoute. El manifiesto configura HTTP→HTTPS redirect y un listener HTTPS con certificado SSL administrado por Google. No declares el servicio listo hasta comprobar que el certificado está activo y curl valida la cadena.

## 7. Pruebas funcionales

Cuando exista una URL HTTPS real:

~~~bash
PUBLIC_URL="https://$(terraform -chdir=terraform output -raw gateway_hostname)"
curl --fail --show-error "$PUBLIC_URL/health"
curl --fail --show-error "$PUBLIC_URL/quotes"

curl --fail --show-error -X POST "$PUBLIC_URL/quotes"   -H 'Content-Type: application/json'   -d '{"pair":"USD/PEN","buy":3.70,"sell":3.75}'
~~~

No sustituyas la URL por una dirección inventada. Guarda las respuestas reales en docs/evidencia/.

## 8. Observabilidad

El módulo de Monitoring crea un dashboard con CPU, memoria y reinicios de contenedores, además de una política de alerta por reinicios de contenedores en el namespace quotes. Estas vistas solo tendrán series de datos cuando el clúster y los workloads estén desplegados y generen telemetría.

Configura un canal de notificación y verifica su recepción como paso operativo adicional. Una política creada sin canal no equivale a una notificación comprobada.

## 9. Destrucción y costos

No destruyas recursos antes de que Kambista confirme la recepción de la entrega y termine la ventana de revisión de 48 horas. Después, revisa el plan de destrucción y elimina únicamente recursos del challenge.

~~~bash
terraform -chdir=terraform plan -destroy -var-file=terraform.tfvars
~~~

Solo con aprobación explícita:

~~~bash
terraform -chdir=terraform destroy -var-file=terraform.tfvars
~~~

La arquitectura incluye GKE Autopilot regional, Gateway/Load Balancer, IP global, certificado SSL, Cloud NAT, PSC, Artifact Registry y MongoDB Atlas; varios componentes generan cargos continuos. Revisa el costo estimado y el presupuesto antes de provisionar. No asumas que los créditos promocionales equivalen a un presupuesto operativo gratuito.

## Estado de cumplimiento

El checklist oficial y las evidencias se controlan en [ENTREGABLES.md](ENTREGABLES.md) y [docs/evidencia/README.md](docs/evidencia/README.md). La entrega solo estará completa cuando la URL HTTPS funcione, el pipeline despliegue, la API persista datos en MongoDB, exista dashboard y alerta verificables, se adjunten las evidencias y el servicio permanezca disponible al menos 48 horas después de abrir el PR.

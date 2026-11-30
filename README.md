# Kambista Cloud Engineer Challenge

Implementación del reto Cloud Engineer de Kambista. El objetivo es desplegar quotes-api en GCP con Terraform, GKE Autopilot, Nginx reverse proxy, MongoDB Atlas, GitHub Actions y observabilidad.

> **Estado actual:** código y diseño en desarrollo. La infraestructura todavía no está desplegada en GCP. No publiques una URL ni afirmes que existen pods, imágenes, métricas o alertas hasta verificarlo en el entorno real.

## Arquitectura y decisiones

- Diagrama: [docs/arquitectura.md](docs/arquitectura.md)
- Decisiones y trade-offs: [docs/decisiones.md](docs/decisiones.md)
- Runbook operativo: [docs/runbook.md](docs/runbook.md)
- Evidencias requeridas: [docs/evidencia/README.md](docs/evidencia/README.md)
- Diseño de red: [docs/red-y-cidr-propuesta.md](docs/red-y-cidr-propuesta.md)
- Controles de costos: [docs/finops-y-proteccion.md](docs/finops-y-proteccion.md)

## Stack seleccionado

| Capa | Tecnología |
|---|---|
| Cloud | Google Cloud Platform |
| Proyecto | manlab02 |
| Región | us-central1 |
| Red | VPC dedicada, subnet y Cloud NAT |
| Kubernetes | GKE Autopilot regional, nodos privados |
| API | Node.js 20, Express y Mongoose |
| Proxy | Nginx en Kubernetes |
| Base de datos | MongoDB Atlas, objetivo GCP us-central1 mediante PSC |
| Secretos | Secret Manager + GKE Secret Manager add-on |
| Imágenes | Artifact Registry |
| CI/CD | GitHub Actions + Workload Identity Federation |
| Observabilidad | Cloud Logging, Managed Prometheus y Cloud Monitoring |

La arquitectura utiliza una VPC nueva dentro de manlab02. No reutiliza ni modifica recursos de otros proyectos o Shared VPC. El proyecto host manlab03 queda fuera del alcance operativo de este repositorio.

## Requisitos previos

- gcloud CLI autenticado con una identidad autorizada en manlab02.
- Terraform CLI compatible con terraform/versions.tf.
- Docker.
- kubectl.
- Acceso de escritura al fork y permisos para configurar variables de repositorio GitHub.
- Cuenta MongoDB Atlas y un clúster GCP en una región compatible con el PSC elegido.
- Dominio controlado por el equipo para emitir y validar el certificado HTTPS administrado.

## 1. Validación local

Desde la raíz del repositorio:

~~~bash
gcloud config set project manlab02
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

Verifica que el proyecto objetivo sea manlab02:

~~~bash
terraform -chdir=terraform plan -var-file=terraform.tfvars
~~~

Revisa el plan completo, recursos, IAM y costos. No ejecutes apply ni destroy sin aprobación explícita del responsable del proyecto.

## 3. Aprovisionamiento

Después de aprobar el plan y el presupuesto:

~~~bash
terraform -chdir=terraform apply -var-file=terraform.tfvars
~~~

Terraform crea la VPC dedicada, subnet, Cloud Router/NAT, GKE Autopilot, Artifact Registry, identidades y secretos, y los recursos de Cloud Monitoring definidos en sus módulos.

MongoDB Atlas no es creado por Terraform. El clúster Atlas y su Private Service Connect service attachment deben configurarse en Atlas y verificarse antes de habilitar el endpoint PSC en Terraform.

## 4. Configuración de MongoDB

Después de desplegar Terraform y crear el clúster Atlas y el endpoint PSC:

1. Configura el endpoint privado y DNS según el procedimiento vigente de Atlas.
2. Comprueba la resolución DNS y conectividad desde un workload de prueba en GKE.
3. Carga el URI privado en Secret Manager usando un archivo local protegido; no lo pases como argumento ni lo escribas en el repositorio.

~~~bash
gcloud secrets versions add quotes-api-mongo-uri \
  --project=manlab02 \
  --data-file=/ruta/segura/mongo-uri.txt
~~~

El archivo debe contener únicamente el URI de conexión y mantenerse fuera del repositorio. El manifiesto SecretProviderClass lee la versión latest como archivo para la API.

## 5. CI/CD

El workflow está en .github/workflows/deploy.yml. Valida el código y construye la imagen en cada push a feature/kambista-platform. El despliegue queda protegido por la variable de repositorio DEPLOY_ENABLED=true para evitar intentos antes de que existan GKE, Artifact Registry, WIF y el secreto.

Antes de habilitar el despliegue:

- Ejecuta Terraform y verifica los outputs del proveedor WIF y la cuenta de servicio.
- Comprueba que la condición OIDC confía en este repositorio y rama.
- Comprueba que el Service Account tenga solo los permisos necesarios.
- Carga el secreto MongoDB y verifica PSC/DNS.
- Configura la variable de repositorio PUBLIC_URL cuando HTTPS esté disponible.
- Configura DEPLOY_ENABLED=true.

El workflow publica las etiquetas sha-<commit> y latest en Artifact Registry y aplica k8s/base mediante Kustomize. El smoke test público se ejecuta cuando PUBLIC_URL está configurada.

## 6. Acceso al clúster y verificación

~~~bash
gcloud container clusters get-credentials kambista-gke-autopilot \
  --region us-central1 \
  --project manlab02

kubectl get pods,svc,ingress -A
kubectl get gateway,httproute -n quotes
kubectl get hpa -n quotes
kubectl rollout status deployment/quotes-api -n quotes
kubectl rollout status deployment/nginx -n quotes
~~~

El proyecto utiliza Gateway API; por ello, además del comando de evidencia solicitado, verifica Gateway y HTTPRoute. El manifiesto inicial del Gateway es HTTP. HTTPS y el certificado administrado deben configurarse y verificarse antes de declarar el servicio listo para evaluación.

## 7. Pruebas funcionales

Cuando exista una URL HTTPS real:

~~~bash
curl --fail --show-error https://<URL_PUBLICA>/health
curl --fail --show-error https://<URL_PUBLICA>/quotes

curl --fail --show-error -X POST https://<URL_PUBLICA>/quotes \
  -H 'Content-Type: application/json' \
  -d '{"pair":"USD/PEN","buy":3.70,"sell":3.75}'
~~~

No sustituyas <URL_PUBLICA> por una URL inventada. Guarda las respuestas reales en docs/evidencia/.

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

La arquitectura incluye GKE Autopilot regional, Gateway/Load Balancer, Cloud NAT, PSC, Artifact Registry y MongoDB Atlas; varios componentes generan cargos continuos. Revisa el costo estimado y el presupuesto antes de provisionar. No asumas que los créditos promocionales equivalen a un presupuesto operativo gratuito.

## Estado de cumplimiento

El checklist oficial y las siete evidencias se controlan en [ENTREGABLES.md](ENTREGABLES.md) y [docs/evidencia/README.md](docs/evidencia/README.md). La entrega solo estará completa cuando la URL HTTPS funcione, el pipeline despliegue, la API persista datos en MongoDB, exista dashboard y alerta verificables, se adjunten las evidencias y el servicio permanezca disponible al menos 48 horas después de abrir el PR.

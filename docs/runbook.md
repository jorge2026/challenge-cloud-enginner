# Runbook — quotes-api

> **Estado:** borrador operativo previo al despliegue. Completar IP, hostname, links de consola, dashboard, alerta y resultados reales después de provisionar. No usar este documento como evidencia de que el servicio ya está desplegado.

## 1. Resumen del servicio

- **Servicio:** quotes-api
- **Responsable:** responsable del repositorio
- **Repositorio:** https://github.com/jorge2026/challenge-cloud-enginner
- **Rama de despliegue:** feature/kambista-platform
- **URL pública:** obtener de terraform output -raw gateway_hostname; usar prefijo https:// después de validar el certificado.
- **Proyecto:** manlab01
- **Región:** us-central1
- **VPC:** vpc002
- **Subnet:** subnet002
- **Clúster:** gke002
- **Namespace:** quotes
- **On-call:** responsable del repositorio.

## 2. Arquitectura

Ver [arquitectura.md](./arquitectura.md). Es un diseño objetivo hasta que se actualice con recursos desplegados.

## 3. Objetivos operativos iniciales

| Señal | Objetivo inicial | Fuente |
|---|---|---|
| Disponibilidad | 99% mensual como objetivo de ejercicio | Health check HTTPS |
| Latencia p95 | Menor a 500 ms como objetivo inicial | Métrica de balanceador/API disponible |
| Errores 5xx | Menor a 1% | Logs/telemetría de Gateway y Nginx |
| Reinicios de contenedor | Investigar más de 2 en 5 minutos | Cloud Monitoring |

Estos objetivos son metas iniciales, no SLOs medidos ni garantizados.

## 4. Accesos y herramientas

~~~bash
gcloud config set project manlab01

gcloud container clusters get-credentials gke002 \
  --region us-central1 \
  --project manlab01
~~~

Verificar contexto antes de operar:

~~~bash
gcloud config get-value project
kubectl config current-context
kubectl get namespaces
~~~

Obtener hostname e IP del Gateway:

~~~bash
terraform -chdir=terraform output -raw gateway_public_ip
terraform -chdir=terraform output -raw gateway_hostname
~~~

No ejecutar comandos destructivos desde un contexto que no corresponda al proyecto manlab01 y al clúster gke002.

## 5. Estado del servicio

~~~bash
kubectl get pods,svc,ingress -A
kubectl get gateway,httproute -n quotes
kubectl get hpa -n quotes
kubectl get events -n quotes --sort-by=.lastTimestamp
~~~

El entregable solicita la captura de Pods, Services e Ingress. Esta implementación utiliza Gateway API; por eso también se debe capturar Gateway y HTTPRoute.

## 6. Despliegue normal

1. Revisar que el push a la rama configurada active GitHub Actions.
2. Confirmar que DEPLOY_ENABLED esté en true solo cuando la infraestructura esté lista.
3. El workflow construye la imagen, publica sha-<commit> y latest, y aplica k8s/base.
4. Verificar rollout:

~~~bash
kubectl rollout status deployment/quotes-api -n quotes --timeout=300s
kubectl rollout status deployment/nginx -n quotes --timeout=300s
kubectl get pods -n quotes -o wide
~~~

5. Verificar Gateway y certificado:

~~~bash
kubectl describe gateway quotes-gateway -n quotes
gcloud compute ssl-certificates describe cert002 --global --project=manlab01
~~~

Esperar a que el Gateway esté PROGRAMMED y el certificado ACTIVE. No publicar la URL HTTPS antes de confirmar ambos estados.

6. Ejecutar smoke tests:

~~~bash
PUBLIC_URL="https://$(terraform -chdir=terraform output -raw gateway_hostname)"
curl --fail --show-error "$PUBLIC_URL/health"
curl --fail --show-error "$PUBLIC_URL/quotes"
~~~

## 7. Rollback

~~~bash
kubectl rollout history deployment/quotes-api -n quotes
kubectl rollout undo deployment/quotes-api -n quotes
kubectl rollout status deployment/quotes-api -n quotes --timeout=300s
~~~

Si el cambio de aplicación incluyó una modificación incompatible del esquema MongoDB, detener el rollback automático y revisar compatibilidad de datos.

## 8. Troubleshooting

### 8.1. API no está Ready

~~~bash
kubectl get pods -n quotes
kubectl describe pods -n quotes -l app.kubernetes.io/name=quotes-api
kubectl logs -n quotes -l app.kubernetes.io/name=quotes-api --tail=200
kubectl logs -n quotes -l app.kubernetes.io/name=quotes-api --previous --tail=200
~~~

Verificar SecretProviderClass, permisos de Workload Identity, montaje CSI y conectividad PSC/DNS.

### 8.2. Nginx devuelve 502/503

~~~bash
kubectl get endpoints -n quotes quotes-api
kubectl logs -n quotes deployment/nginx --tail=200
kubectl describe service quotes-api -n quotes
~~~

Confirmar que el Service selecciona los Pods Ready y que Nginx apunta a quotes-api:3000.

### 8.3. Gateway no recibe tráfico o HTTPS no está activo

~~~bash
kubectl describe gateway quotes-gateway -n quotes
kubectl describe httproute quotes-route -n quotes
kubectl describe httproute quotes-http-redirect -n quotes
kubectl get gateway -n quotes -o yaml
gcloud compute ssl-certificates describe cert002 --global --project=manlab01
~~~

Revisar condiciones Accepted/Programmed, IP asignada, estado ACTIVE del certificado, hostname sslip.io y redirección HTTP→HTTPS.

### 8.4. HPA no escala

~~~bash
kubectl describe hpa quotes-api -n quotes
kubectl get hpa quotes-api -n quotes
kubectl top pods -n quotes
~~~

Verificar requests de CPU en Deployment y disponibilidad de métricas.

### 8.5. Pipeline falla

- Revisar el log de GitHub Actions.
- Confirmar que el push corresponde a la rama permitida por WIF.
- Confirmar que WIF_PROVIDER y WIF_SERVICE_ACCOUNT coinciden con los outputs de Terraform.
- Verificar Artifact Registry writer y permisos de GKE.
- No crear ni descargar claves JSON para resolver errores de autenticación.

## 9. MongoDB y persistencia

La base de datos es el clúster MongoDB Atlas existente `Cluster01` (Dedicated M10, GCP `CENTRAL_US` / `us-central1`, MongoDB 9.0.7) del proyecto Atlas `challenge`. Su estado fue consultado directamente y la conexión de administración funcionó. No hay StatefulSet/PVC MongoDB en este diseño.

El service attachment GCP de Atlas ya fue suministrado: `projects/p-mqfn0qumkvd4sdrlmpoxea2i/regions/us-central1/serviceAttachments/sa-us-central1-6b0c715847499b6d2a7394f4`. El endpoint consumidor PSC en la VPC `vpc002` se crea mediante Terraform. Después de crear el forwarding rule, registra la interfaz en Atlas con `atlas privateEndpoints gcp interfaces create`, usando el `endpointServiceId` que devuelve `atlas privateEndpoints gcp list`, el nombre `psc002-endpoint`, la IP reservada de Terraform y el proyecto consumidor `manlab01`. Confirma que PSC port mapping esté habilitado antes de registrar la interfaz.

Verificar:
- Clúster Atlas Cluster01 activo en GCP CENTRAL_US / us-central1 (verificado en la última inspección).
- Service attachment Atlas suministrado; verificar en Atlas que PSC port mapping esté habilitado.
- Interfaz del endpoint consumidor registrada en Atlas y estado GCP PSC `ACCEPTED` (validar con `terraform output atlas_psc_connection_status`).
- DNS privado resuelve al endpoint privado esperado.
- La API puede leer quotes y crear una cotización.
- Los backups y la retención de Atlas están habilitados según el plan contratado.

No registrar ni imprimir MONGO_URI en logs o terminal.

## 10. Secretos

El secreto `secret002` vive en Secret Manager y se monta mediante el add-on GKE CSI. Para rotarlo:

1. Crear/rotar credenciales MongoDB en Atlas.
2. Actualizar una nueva versión del secreto usando un archivo seguro.
3. Reiniciar los Pods para que consuman la versión nueva, si el mecanismo de actualización no refresca el archivo en el tiempo esperado.
4. Validar /health y /quotes.
5. Revocar la credencial anterior después de confirmar el servicio.

## 11. Observabilidad y alertas

Dashboard: quotes-api — GKE.  
Métricas: CPU, memoria y reinicios de contenedores.  
Alerta: más de dos reinicios de contenedores en cinco minutos en namespace `quotes`.  
Canal de correo: `email-alerts002`, creado por Terraform y asociado a la política. El destinatario se define localmente en `notification_email` dentro de `terraform.tfvars`, que no se versiona.

Después del despliegue, verificar el canal en Cloud Monitoring, completar la verificación de correo si Google la solicita y probar la recepción. Los recursos de dashboard y alert policy definidos por Terraform no prueban por sí solos que existan series de métricas.

## 12. Cloud Armor

Terraform crea la política global `armor002` con reglas WAF OWASP CRS 4.22 para SQLi y XSS. El manifiesto `k8s/base/backend-security-policy.yaml` aplica `GCPBackendPolicy/backend-security-002` al Service `nginx`.

Verificar asociación:

~~~bash
kubectl describe gcpbackendpolicy backend-security-002 -n quotes
gcloud compute security-policies describe armor002 --project=manlab01
~~~

No considerar el backend protegido hasta confirmar que la política está adjunta y revisar los logs de solicitudes bloqueadas/permitidas.

## 13. Backups y restore

- **Motor:** MongoDB Atlas.
- **Política de backup:** pendiente de verificar en el proyecto y plan Atlas.
- **Retención:** pendiente.
- **Restore test:** pendiente de ejecutar y documentar.
- **Procedimiento:** seguir el mecanismo de restore soportado por el plan Atlas contratado; registrar fecha, cluster y resultado sin exponer credenciales.

## 14. Costos y apagado

Los costos de GKE Autopilot regional, Gateway/Load Balancer, IP global, certificado, Cloud NAT, PSC, Artifact Registry, logging y Atlas deben revisarse en Billing.

No destruir recursos antes de completar la ventana de revisión de 48 horas y obtener autorización. El clúster GKE tiene deletion_protection=true por defecto. Para un teardown autorizado, generar y revisar el plan con -var="cluster_deletion_protection=false"; aplicar únicamente si el plan afecta solo recursos administrados por este estado.

## 15. Evidencias de entrega

Seguir [evidencia/README.md](./evidencia/README.md). Registrar la hora de apertura del PR y verificar disponibilidad continua durante al menos 48 horas.

## 16. Contactos y escalamiento

- Responsable: responsable del repositorio.
- Soporte GCP: https://cloud.google.com/support
- Soporte MongoDB Atlas: https://www.mongodb.com/support

**Última actualización:** borrador previo al despliegue.

# Runbook — quotes-api

## 1. Datos del servicio

| Dato | Valor |
|---|---|
| URL | https://136.69.79.233.sslip.io |
| Proyecto GCP | manlab01 |
| Región | us-central1 |
| VPC / subnet | vpc002 / subnet002 |
| Clúster | gke002 |
| Namespace | quotes |
| API | quotes-api |
| Proxy | nginx |
| Base de datos | MongoDB Atlas Cluster01 por PSC |

## 2. Acceso y contexto

~~~bash
gcloud config set project manlab01
gcloud container clusters get-credentials gke002 --region=us-central1 --project=manlab01

gcloud config get-value project
kubectl config current-context
~~~

Confirmar el proyecto y clúster antes de ejecutar cambios.

## 3. Verificación de estado

~~~bash
kubectl get pods,svc,ingress -A
kubectl get gateway,httproute -n quotes
kubectl get hpa -n quotes
kubectl rollout status deployment/quotes-api -n quotes --timeout=300s
kubectl rollout status deployment/nginx -n quotes --timeout=300s

curl -i https://136.69.79.233.sslip.io/health
curl -i https://136.69.79.233.sslip.io/quotes
~~~

Resultado esperado: Gateway PROGRAMMED=True, certificado cert002 ACTIVE, Pods Ready y /health HTTP 200 con MongoDB connected.

## 4. Despliegue

El flujo normal se ejecuta desde GitHub Actions al hacer push a feature/kambista-platform o mediante workflow_dispatch. El workflow:

1. Valida Terraform y sintaxis Node.js.
2. Construye la imagen.
3. Se autentica en GCP con Workload Identity Federation.
4. Publica la imagen en Artifact Registry con tag sha-<commit>.
5. Aplica k8s/base.
6. Espera el rollout de quotes-api y nginx.
7. Ejecuta pruebas HTTPS de /health y /quotes.

Variables del repositorio:
- DEPLOY_ENABLED=true
- PUBLIC_URL=https://136.69.79.233.sslip.io

No usar claves JSON de Service Accounts.

## 5. Diagnóstico

### API no está Ready

~~~bash
kubectl get pods -n quotes
kubectl describe pods -n quotes -l app.kubernetes.io/name=quotes-api
kubectl logs -n quotes deployment/quotes-api --tail=200
kubectl logs -n quotes deployment/quotes-api --previous --tail=200
kubectl get events -n quotes --sort-by=.lastTimestamp
~~~

Revisar SecretProviderClass, montaje CSI, permisos de Workload Identity, DNS/PSC y conexión Atlas. No imprimir MONGO_URI.

### NGINX devuelve 502/503

~~~bash
kubectl get endpoints -n quotes nginx quotes-api
kubectl logs -n quotes deployment/nginx --tail=200
kubectl describe service quotes-api -n quotes
~~~

Confirmar que quotes-api tenga endpoints Ready y que NGINX apunte al Service quotes-api:3000.

### Gateway o HTTPS falla

~~~bash
kubectl describe gateway quotes-gateway -n quotes
kubectl describe httproute quotes-route -n quotes
gcloud compute ssl-certificates describe cert002 --global --project=manlab01
~~~

Verificar PROGRAMMED=True, certificado ACTIVE, IP y hostname.

## 6. MongoDB y secretos

La API usa Secret Manager secret002, montado en /var/run/secrets/mongodb/MONGO_URI mediante CSI.

Para rotar:
1. Crear o rotar el usuario de aplicación en Atlas.
2. Subir una nueva versión del secreto desde un archivo local protegido.
3. Esperar la actualización del montaje o reiniciar el Deployment si es necesario.
4. Confirmar /health con mongo=connected.
5. Revocar la credencial anterior cuando la nueva esté validada.

No incluir URI ni contraseña en Git, YAML, logs o argumentos de comandos.

## 7. Cloud Armor

Política: armor002. Backend objetivo: Service nginx. Recurso: GCPBackendPolicy/backend-security-002.

~~~bash
gcloud compute security-policies describe armor002 --global --project=manlab01
kubectl get gcpbackendpolicy backend-security-002 -n quotes -o yaml
~~~

Estado verificado: Attached=True. Reglas WAF SQLi/XSS CRS 4.22, sensibilidad 1, deny(403). Revisar logs y falsos positivos. Rate limiting y protección avanzada de bots no están configurados.

## 8. Monitoring y alertas

Dashboard: quotes-api — GKE. Métricas: CPU, memoria y reinicios.  
Alerta: más de dos reinicios de contenedor en cinco minutos.  
Canal: email-alerts002.

- [Dashboard de Cloud Monitoring](https://console.cloud.google.com/monitoring/dashboards?project=manlab01)
- [Políticas de alerta](https://console.cloud.google.com/monitoring/alerting/policies?project=manlab01)

Revisar las métricas y el estado de la política. La entrega del correo debe probarse por separado.

## 9. Rollback

~~~bash
kubectl rollout history deployment/quotes-api -n quotes
kubectl rollout undo deployment/quotes-api -n quotes
kubectl rollout status deployment/quotes-api -n quotes --timeout=300s
~~~

Si hubo cambios incompatibles en el esquema de MongoDB, revisar compatibilidad antes de revertir.

## 10. Backups y recuperación

MongoDB es administrado por Atlas. La política de backup, retención y prueba de restauración deben confirmarse en el plan contratado. No afirmar que existe una restauración probada hasta documentarla.

## 11. Costos y apagado

No destruir durante la revisión ni antes de completar las 48 horas posteriores a la apertura del PR. Después, obtener autorización y revisar el plan:

~~~bash
terraform -chdir=terraform plan -destroy -var-file=terraform.tfvars -var="cluster_deletion_protection=false" -out=destroy.tfplan
terraform -chdir=terraform show destroy.tfplan
~~~

Aplicar solo si el plan afecta los recursos de este entorno:

~~~bash
terraform -chdir=terraform apply destroy.tfplan
~~~

Atlas no está administrado por este estado de Terraform; revisar su endpoint y clúster por separado.

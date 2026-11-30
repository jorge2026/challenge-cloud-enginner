# Evidencias — Cloud Platform

Esta carpeta concentra las evidencias que exige ENTREGABLES.md. No se deben crear capturas ficticias ni marcar una evidencia como completada hasta obtenerla del entorno real.

## Checklist oficial

- [ ] URL pública o IP del servicio desplegado y funcionando.
- [ ] Mantener el servicio disponible durante al menos 48 horas después de abrir el PR.
- [ ] Captura del endpoint privado GCP en Atlas y del PSC forwarding rule aceptado en manlab01 (evidencia técnica adicional).
- [ ] Captura de `kubectl get pods,svc,ingress -A` mostrando los recursos en estado esperado.
- [ ] Captura adicional de `kubectl get gateway,httproute -n quotes`, porque la solución usa Gateway API en lugar de Ingress.
- [ ] Captura del pipeline de GitHub Actions en verde.
- [x] Captura y salida de Artifact Registry con una imagen de quotes-api.
- [ ] Captura del dashboard de Cloud Monitoring con métricas.
- [ ] Captura o export de la política de alerta configurada.
- [ ] Salida real de `curl https://<URL_PUBLICA>/health`.
- [ ] Salida real de `curl https://<URL_PUBLICA>/quotes`.

## Evidencia recibida: Docker y Artifact Registry

### 04 — Artifact Registry (evidencia oficial)

![Artifact Registry — repositorio registry002 con la imagen quotes-api](04-artifact-registry.webp)

La captura muestra Google Cloud Artifact Registry, proyecto `manlab01`, ubicación `us-central1`, repositorio Docker `registry002` y la imagen `quotes-api` listada.

**Salida de Artifact Registry compartida el 30/11/2026:**

| Campo | Valor |
|---|---|
| Imagen | `us-central1-docker.pkg.dev/manlab01/registry002/quotes-api` |
| Digest | `sha256:98a456209033b72c22fc2dd3705b647571c8995ff44c782151bbed56e8a40943` |
| Tag | `manual-20261130035024` |
| Creada / actualizada | `2026-11-30T03:50:43` |
| Tamaño reportado | `52,051,086 bytes` (aprox. 49.6 MiB) |

Este registro confirma la publicación de esa versión en Artifact Registry. La verificación de que GKE ejecuta exactamente ese digest debe hacerse por separado con `kubectl get pods -n quotes -o jsonpath=...` o inspeccionando el campo `imageID` de los Pods.

### Evidencia complementaria — Docker Desktop

![Docker Desktop — imagen local construida para el registro de GCP](04b-docker-desktop-local-image.webp)

Esta captura es complementaria: muestra una imagen local con etiqueta `manual-20261130035024` y tamaño aproximado de 149.05 MB. No sustituye la evidencia oficial del repositorio remoto de Artifact Registry. El tamaño local y el tamaño reportado por el registro pueden diferir por la representación/compresión de las capas.

## Estado observado de HTTPS — 30/11/2026

Se recibió la siguiente salida real de `gcloud compute ssl-certificates describe cert002 --global --project=manlab01`:

- Certificado: `cert002`
- Dominio: `136.69.79.233.sslip.io`
- Estado del certificado: `PROVISIONING`
- Estado del dominio: `FAILED_NOT_VISIBLE`

**HTTPS todavía no está completado.** Google no ha podido verificar que el hostname sea visible y apunte al frontend del balanceador. No marcar la evidencia HTTPS como completada ni iniciar la ventana de disponibilidad de 48 horas hasta que el certificado esté `ACTIVE`, el Gateway esté `PROGRAMMED` y las pruebas HTTPS funcionen.

### Diagnóstico requerido

El módulo Terraform `terraform/modules/public-edge` deriva el hostname desde la IP global reservada y crea `cert002` para ese hostname. El manifiesto `k8s/base/gateway.yaml` asigna al Gateway la dirección nombrada `ip002` y enlaza el certificado precompartido `cert002`. Deben coincidir la IP reservada, el hostname, la resolución DNS y la IP frontal del balanceador.

Ejecutar desde la raíz del repositorio:

~~~bash
IP="$(terraform -chdir=terraform output -raw gateway_public_ip)"
HOST="$(terraform -chdir=terraform output -raw gateway_hostname)"
printf 'IP reservada: %s\\nHostname: %s\\n' "$IP" "$HOST"

dig +short "$HOST" A @8.8.8.8
gcloud compute addresses describe ip002 --global --project=manlab01 \\
  --format="yaml(address,status)"

gcloud compute forwarding-rules list --global --project=manlab01 \\
  --filter="IPAddress=$IP" \\
  --format="table(name,IPAddress,IPProtocol,portRange,target)"

kubectl get gateway quotes-gateway -n quotes -o yaml
kubectl describe gateway quotes-gateway -n quotes

gcloud compute ssl-certificates describe cert002 --global --project=manlab01 \\
  --format="yaml(managed.status,managed.domainStatus)"
~~~

Criterios para revisar el resultado:

1. `HOST` debe ser exactamente el dominio configurado en `cert002`.
2. La consulta DNS A de `HOST` debe devolver la misma `IP` reservada en Terraform.
3. El forwarding rule global del Gateway debe usar esa misma IP.
4. El Gateway debe reportar condiciones saludables y `Programmed=True`.
5. Después de corregir cualquier discrepancia, esperar la reconciliación del balanceador y volver a consultar el certificado. No borrar ni recrear recursos a ciegas.

## Comandos para capturas

~~~bash
kubectl get pods,svc,ingress -A
kubectl get gateway,httproute -n quotes
kubectl get hpa -n quotes
~~~

~~~bash
terraform -chdir=terraform output -raw gateway_public_ip
terraform -chdir=terraform output -raw gateway_hostname
kubectl describe gateway quotes-gateway -n quotes
gcloud compute ssl-certificates describe cert002 --global --project=manlab01
~~~

~~~bash
PUBLIC_URL="https://$(terraform -chdir=terraform output -raw gateway_hostname)"
curl --fail --show-error "$PUBLIC_URL/health"
curl --fail --show-error "$PUBLIC_URL/quotes"
~~~

~~~bash
gcloud artifacts docker images list \\
  us-central1-docker.pkg.dev/manlab01/registry002 \\
  --include-tags
~~~

## Registro de disponibilidad 48 horas

Completar después de abrir el PR y de verificar que el servicio público funciona:

- PR:
- URL pública:
- Fecha/hora de apertura (UTC):
- Fecha/hora de fin de ventana (UTC):
- Verificación inicial:
- Verificación intermedia:
- Verificación final:
- Incidentes durante la ventana:

No abrir el PR de entrega antes de que la URL pública y las evidencias principales estén listas. No destruir recursos hasta que termine la ventana de revisión y la limpieza sea autorizada.

## Convención de nombres de evidencias

- 01-kubernetes.png
- 02-gateway-https.png
- 03-github-actions.png
- 04-artifact-registry.webp
- 04b-docker-desktop-local-image.webp (complementaria)
- 05-cloud-monitoring.png
- 06-alert-policy.png
- 07-health.txt
- 08-quotes.txt
- 09-availability-48h.md

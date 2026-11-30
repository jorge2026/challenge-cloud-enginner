# Evidencias — Cloud Platform

Esta carpeta concentra las evidencias que exige ENTREGABLES.md. No se deben crear capturas ficticias ni marcar una evidencia como completada hasta obtenerla del entorno real.

## Checklist oficial

- [ ] URL pública o IP del servicio desplegado y funcionando.
- [ ] Mantener el servicio disponible durante al menos 48 horas después de abrir el PR.
- [ ] Captura del endpoint privado GCP en Atlas y del PSC forwarding rule aceptado en manlab01 (evidencia técnica adicional).
- [ ] Captura de `kubectl get pods,svc,ingress -A` mostrando los recursos en estado esperado.
- [ ] Captura adicional de `kubectl get gateway,httproute -n quotes`, porque la solución usa Gateway API en lugar de Ingress.
- [ ] Captura del pipeline de GitHub Actions en verde.
- [x] Captura de Artifact Registry con al menos una imagen de quotes-api.
- [ ] Captura del dashboard de Cloud Monitoring con métricas.
- [ ] Captura o export de la política de alerta configurada.
- [ ] Salida real de `curl https://<URL_PUBLICA>/health`.
- [ ] Salida real de `curl https://<URL_PUBLICA>/quotes`.

## Evidencia recibida: Docker y Artifact Registry

### 04 — Artifact Registry (evidencia oficial)

![Artifact Registry — repositorio registry002 con la imagen quotes-api](04-artifact-registry.webp)

La captura muestra Google Cloud Artifact Registry, proyecto `manlab01`, ubicación `us-central1`, repositorio Docker `registry002` y la imagen `quotes-api` listada.

### Evidencia complementaria — Docker Desktop

![Docker Desktop — imagen local construida para el registro de GCP](04b-docker-desktop-local-image.webp)

Esta captura es complementaria: muestra una imagen local con etiqueta `manual-20261130035024` y tamaño aproximado de 149.05 MB. No sustituye la evidencia oficial del repositorio remoto de Artifact Registry.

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
gcloud artifacts docker images list \
  us-central1-docker.pkg.dev/manlab01/registry002 \
  --include-tags
~~~

## Registro de disponibilidad 48 horas

Completar después de abrir el PR:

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

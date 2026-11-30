# Evidencias — Kambista Cloud Engineer Challenge

Esta carpeta concentra las evidencias que exige ENTREGABLES.md. No se deben crear capturas ficticias ni marcar una evidencia como completada hasta obtenerla del entorno real.

## Checklist oficial

- [ ] URL pública o IP del servicio desplegado y funcionando.
- [ ] Mantener el servicio disponible durante al menos 48 horas después de abrir el PR.
- [ ] Captura del endpoint privado GCP en Atlas y del PSC forwarding rule aceptado en manlab01 (evidencia técnica adicional).
- [ ] Captura de kubectl get pods,svc,ingress -A mostrando los recursos en estado esperado.
- [ ] Captura adicional de kubectl get gateway,httproute -n quotes, porque la solución usa Gateway API en lugar de Ingress.
- [ ] Captura del pipeline de GitHub Actions en verde.
- [ ] Captura de Artifact Registry con al menos una imagen de quotes-api.
- [ ] Captura del dashboard de Cloud Monitoring con métricas.
- [ ] Captura o export de la política de alerta configurada.
- [ ] Salida real de curl https://<URL_PUBLICA>/health.
- [ ] Salida real de curl https://<URL_PUBLICA>/quotes.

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
gcloud compute ssl-certificates describe kambista-challenge-gateway-cert --global --project=manlab01
~~~

~~~bash
PUBLIC_URL="https://$(terraform -chdir=terraform output -raw gateway_hostname)"
curl --fail --show-error "$PUBLIC_URL/health"
curl --fail --show-error "$PUBLIC_URL/quotes"
~~~

~~~bash
gcloud artifacts docker images list   us-central1-docker.pkg.dev/manlab01/kambista-challenge   --include-tags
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

No abrir el PR de entrega antes de que la URL pública y las evidencias principales estén listas. No destruir recursos hasta que Kambista confirme la recepción y termine la revisión.

## Convención de nombres sugerida

- 01-kubernetes.png
- 02-gateway-https.png
- 03-github-actions.png
- 04-artifact-registry.png
- 05-cloud-monitoring.png
- 06-alert-policy.png
- 07-health.txt
- 08-quotes.txt
- 09-availability-48h.md

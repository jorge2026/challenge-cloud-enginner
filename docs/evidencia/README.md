# Evidencias de entrega

Carpeta de evidencias para ENTREGABLES.md. Solo se marca como completado lo que está verificado. Las capturas deben corresponder al entorno real.

## Estado

| Requisito | Estado | Evidencia |
|---|---|---|
| URL pública funcionando | Verificado | https://136.69.79.233.sslip.io |
| Servicio disponible 48 h después del PR | Pendiente | PR aún no abierto |
| Pods, Services e Ingress | Salida generada localmente; captura por subir | 01-kubernetes.txt / 01-kubernetes.png |
| Gateway y HTTPRoute | Salida generada localmente; captura por subir | 02-gateway.txt / 02-gateway-https.png |
| GitHub Actions en verde | Verificado; captura por subir | Workflow 146 |
| Artifact Registry | Captura existente | 04-artifact-registry.webp |
| Cloud Monitoring | Configurado; captura por subir | 05-cloud-monitoring.png |
| Alerta | Configurada; captura por subir | 06-alert-policy.png |
| GET /health | HTTP 200; MongoDB connected | 07-health.txt |
| GET /quotes | HTTP 200; count=0, items=[] | 08-quotes.txt |

## Estado técnico adicional

- Gateway quotes-gateway: PROGRAMMED=True.
- Certificado cert002: ACTIVE.
- GKE: 2 réplicas de quotes-api y 2 de nginx Running en la última validación.
- Imagen desplegada: us-central1-docker.pkg.dev/manlab01/registry002/quotes-api:sha-c1d969816cf5ed27417dda5214dd49217e978c3b.
- MongoDB Atlas: conexión confirmada por /health.
- PSC: GCP ACCEPTED y Atlas AVAILABLE.
- Cloud Armor armor002: GCPBackendPolicy/backend-security-002 con Attached=True.
- Ejecución GitHub Actions 146: Success. [Ver ejecución](https://github.com/jorge2026/challenge-cloud-enginner/actions/runs/46394422657).

## Capturas que faltan subir

Guardar en esta carpeta:

- 01-kubernetes.png — kubectl get pods,svc,ingress -A.
- 02-gateway-https.png — Gateway PROGRAMMED y certificado ACTIVE.
- 03-github-actions.png — ejecución 146 en verde.
- 05-cloud-monitoring.png — dashboard con métricas visibles.
- 06-alert-policy.png — política habilitada y condición.
- 09-cloud-armor.png — política armor002 y Attached=True (bonus).
- 10-psc-atlas.png — endpoint Atlas AVAILABLE y PSC GCP ACCEPTED (evidencia adicional).

La captura de Artifact Registry existente muestra una imagen anterior. Actualizarla si se quiere mostrar el tag SHA publicado por GitHub Actions.

## Pruebas funcionales

La última prueba GET /quotes devolvió una lista vacía. El endpoint POST /quotes está implementado, pero falta probar la creación de un registro sintético antes de afirmar que el contrato completo GET/POST fue validado.

No usar cotizaciones reales para una prueba. Identificar el registro como dato de prueba y retirarlo después mediante un procedimiento autorizado.

## Registro de disponibilidad de 48 horas

El FAQ exige mantener el servicio disponible durante al menos 48 horas después de abrir el PR. El periodo todavía no comenzó.

Completar al abrir el PR:

- PR:
- Fecha/hora de apertura (UTC):
- Fecha/hora de fin de ventana (UTC):
- Comprobación inicial:
- Comprobación intermedia:
- Comprobación final:
- Incidentes:

No destruir los recursos durante la revisión. La limpieza se realiza después de completar la ventana y recibir confirmación.

## Salidas de terminal

Los archivos TXT generados localmente con tee deben agregarse a Git antes de abrir el PR. Revisar que no incluyan secretos, tokens ni datos sensibles.

# Evidencias de entrega

Las evidencias deben corresponder al entorno real. No se marcan como completas hasta adjuntarlas al repositorio.

## Estado actual

| Requisito | Estado |
|---|---|
| URL pública HTTPS | Verificada: https://136.69.79.233.sslip.io |
| `GET /health` | HTTP 200; MongoDB conectado en la última validación |
| `GET /quotes` | HTTP 200; lista vacía en la última validación |
| `POST /quotes` | Implementado; falta prueba funcional con dato sintético |
| Pods y Services GKE | Estado Running verificado previamente; falta adjuntar captura actual |
| Gateway y certificado | PROGRAMMED / ACTIVE verificados previamente; falta adjuntar captura |
| GitHub Actions | Ejecución #147: Success; falta adjuntar captura |
| Artifact Registry | Captura existente, pero corresponde a una imagen anterior; actualizar |
| Cloud Monitoring | Dashboard y alerta configurados; faltan capturas |
| Cloud Armor | Política asociada; falta evidencia de pruebas SQLi/XSS con respuesta 403 |
| Ventana de 48 horas | No iniciada: el PR aún no está abierto |

## Recolectar salidas

Desde la raíz del repositorio, con `gcloud` y `kubectl` autenticados:

```bash
chmod +x scripts/collect-evidence.sh
./scripts/collect-evidence.sh
```

El script guarda salidas de Kubernetes, Gateway, HPA, Artifact Registry, Monitoring, Cloud Armor, PSC y las pruebas HTTPS en esta carpeta. Revisa cada archivo antes de subirlo. No publiques credenciales, URI de MongoDB, tokens ni kubeconfig.

Para validar también la escritura en MongoDB, y solo si confirmas que Cluster01 es el entorno de prueba, ejecuta:

```bash
RUN_POST_TEST=true ./scripts/collect-evidence.sh
```

Esto crea una cotización sintética con `source=prueba-tecnica` y la consulta de nuevo. El registro queda almacenado en Atlas; conserva la evidencia y elimínalo después desde Atlas. No lo ejecutes contra una base con datos reales.

## Capturas que exige la entrega

- [ ] `01-kubernetes.png`: salida de `kubectl get pods,svc,ingress -A`, mostrando los Pods del reto en estado Running.
- [ ] `02-gateway-https.png`: Gateway PROGRAMMED y certificado ACTIVE.
- [ ] `03-github-actions.png`: ejecución #147 en verde.
- [ ] `04-artifact-registry.png`: imagen de quotes-api con el tag SHA desplegado.
- [ ] `05-cloud-monitoring.png`: dashboard con CPU, memoria y reinicios.
- [ ] `06-alert-policy.png`: política de alerta habilitada y condición.
- [ ] `07-cloud-armor.png`: política armor002 asociada al backend NGINX.
- [ ] `08-cloud-armor-tests.png`: pruebas autorizadas SQLi/XSS y respuesta HTTP 403.

Pruebas manuales en este entorno:

```bash
curl -i 'https://136.69.79.233.sslip.io/quotes?q=%27%20OR%201%3D1--'
curl -i 'https://136.69.79.233.sslip.io/quotes?q=%3Cscript%3Ealert(1)%3C%2Fscript%3E'
```

Guardar las respuestas. El resultado esperado de una coincidencia WAF es HTTP 403; si no ocurre, registrar el resultado real y no afirmar que la regla bloqueó la solicitud.
- [ ] `09-psc-atlas.png`: PSC ACCEPTED en GCP y endpoint AVAILABLE en Atlas.

## Salidas HTTP

El script genera:
- `10-health.txt`: respuesta de `GET /health`.
- `11-quotes.txt`: respuesta de `GET /quotes`.

La última validación de `GET /quotes` devolvió `count=0` e `items=[]`. El endpoint `POST /quotes` está implementado, pero falta probarlo con un registro sintético. El modo opcional genera `12-post-quotes.txt`, `13-get-test-quote.txt` y `12-post-test-pair.txt`.

## Registro de disponibilidad de 48 horas

El periodo empieza al abrir el PR hacia `kambista/challenge-cloud-enginner`. Mantener el servicio disponible durante al menos 48 horas desde esa apertura.

- **PR:**
- **Fecha/hora de apertura (UTC):**
- **Fecha/hora de fin (UTC):**
- **Verificación inicial:**
- **Verificación intermedia:**
- **Verificación final:**
- **Incidentes:**

No destruir recursos durante la ventana. Después de la revisión y confirmación de recepción, ejecutar la limpieza autorizada de Terraform y revisar Atlas por separado.

## Ejecución del pipeline

[GitHub Actions — ejecución #147](https://github.com/jorge2026/challenge-cloud-enginner/actions/runs/46399615276)

# Arquitectura — Cloud Platform

> **Estado:** diseño objetivo versionado; todavía no es un diagrama as-built. Actualizar IP/hostname, estado de certificado y relaciones después del despliegue y las pruebas.

~~~mermaid
flowchart TB
    client["Internet / clientes"]
    gha["GitHub Actions<br/>OIDC + Workload Identity Federation"]
    ar["Artifact Registry<br/>registry002 / quotes-api:sha-commit"]
    subgraph gcp["Google Cloud — manlab01 / us-central1"]
      subgraph vpc["VPC vpc002 / subnet002"]
        nat["Cloud Router router002 + Cloud NAT nat002<br/>egress de nodos privados"]
        subgraph gke["GKE Autopilot gke002 — nodos privados"]
          nginx["Nginx Deployment<br/>reverse proxy"]
          api["quotes-api Deployment<br/>2 réplicas mínimas + HPA"]
          nginx --> api
        end
        psc["PSC consumer endpoint psc002-endpoint / psc002-ip<br/>Atlas service attachment supplied; verify port mapping + ACCEPTED"]
      end
      gw["GKE Gateway API<br/>External Application Load Balancer<br/>HTTP redirect → HTTPS"]
      armor["Cloud Armor armor002<br/>OWASP CRS 4.22 · SQLi + XSS"]
      gw --> armor --> nginx
      ip["IP global ip002 + certificado cert002<br/>hostname dinámico sslip.io"]
      sm["Secret Manager secret002<br/>MongoDB URI"]
      mon["Cloud Logging + Cloud Monitoring<br/>Managed Prometheus, dashboard y alerta"]
    end
    atlas["MongoDB Atlas Cluster01<br/>GCP CENTRAL_US / us-central1 · M10<br/>service attachment recibido; port mapping y conexión pendientes de verificar"]

    client --> gw
    ip -.-> gw
    gha -->|"build / push"| ar
    gha -->|"deploy vía kubectl"| gke
    ar -->|"pull de imagen"| api
    api -->|"lectura CSI / Workload Identity"| sm
    api --> psc --> atlas
    api -.-> mon
    nginx -.-> mon
    nat -.->|"egress general; no es el camino PSC"| gke
~~~

## Componentes y flujos

1. **Entrada pública:** GKE Gateway API con la clase `gke-l7-global-external-managed` crea el balanceador externo. Cloud Armor `armor002` se adjunta al backend Service `nginx` mediante `GCPBackendPolicy` y aplica reglas OWASP CRS 4.22 para SQLi y XSS a sensibilidad 1. Es una política global de backend; la facturación y el nivel de servicio dependen de la configuración de Cloud Armor de la cuenta. Terraform reserva la IP global `ip002` y el certificado SSL administrado `cert002`. El hostname se deriva de la IP usando sslip.io. El certificado debe llegar a ACTIVE y el Gateway a PROGRAMMED antes de declarar HTTPS operativo.
2. **Redirección:** el listener HTTP/80 usa una HTTPRoute con RequestRedirect hacia HTTPS.
3. **Proxy:** Nginx recibe el tráfico HTTPS ya terminado en el Gateway y lo reenvía al Service interno quotes-api, conservando Host, X-Forwarded-For y X-Forwarded-Proto.
4. **API:** Node.js/Express se ejecuta en GKE Autopilot con dos réplicas mínimas, probes, límites de recursos y HPA.
5. **Base de datos:** MongoDB Atlas queda fuera de Kubernetes. El clúster existente Cluster01 es Dedicated M10, GCP CENTRAL_US / us-central1, MongoDB 9.0.7. La conexión privada objetivo usa PSC port mapping: un endpoint consumidor en `vpc002` y el service attachment generado por Atlas. El service attachment de Atlas ya fue suministrado. Terraform configura el forwarding rule consumidor; todavía deben verificarse el port mapping en Atlas, el estado PSC ACCEPTED, el DNS privado y la cadena de conexión privada.
6. **Secretos:** Secret Manager guarda el URI. El GKE Secret Manager add-on lo monta como archivo mediante SecretProviderClass; no se guarda el valor en Git ni en un Kubernetes Secret.
7. **Entrega:** GitHub Actions usa OIDC y Workload Identity Federation para publicar la imagen en `registry002` y aplicar Kustomize en GKE.
8. **Operación:** Cloud Logging recoge logs de GKE; Managed Prometheus y Cloud Monitoring proporcionan métricas, dashboard y alerta.

## Límites de red y seguridad

- Todos los recursos nuevos se crean en `manlab01`.
- La VPC nueva `vpc002` será independiente en `us-central1`. La VPC preexistente `vpc001`, sus subredes, rutas, router, peering y direcciones IP en uso quedan fuera del alcance y no se modificarán.
- Los nodos GKE son privados. El endpoint de control plane permanece público en la configuración actual y debe protegerse con IAM y controles de acceso.
- Cloud NAT da egreso general a nodos privados. El tráfico hacia Atlas debe usar PSC y DNS privado, no NAT.
- Cloud Armor utiliza una política global de backend; las reglas WAF SQLi y XSS se aplican en el backend del Gateway. Revisar logs y falsos positivos después de habilitar tráfico real.
- No se almacenan claves JSON ni credenciales MongoDB en el repositorio.

## Cambios obligatorios para convertirlo en diagrama final

- Sustituir “pendiente” por el hostname/IP y estado reales.
- Confirmar el endpoint service Atlas GCP y su service attachment.
- Verificar estado ACTIVE del certificado SSL y PROGRAMMED del Gateway.
- Confirmar la configuración de DNS privado de Atlas.
- Actualizar el diagrama solo con recursos desplegados y verificados.

# Arquitectura — Kambista Cloud Engineer Challenge

> **Estado:** diseño objetivo versionado; todavía no es un diagrama as-built. Actualizar componentes, IP/hostname, certificados y relaciones después del despliegue y las pruebas.

~~~mermaid
flowchart TB
    client["Internet / clientes"]
    gha["GitHub Actions<br/>OIDC + Workload Identity Federation"]
    ar["Artifact Registry<br/>quotes-api:sha-commit"]
    subgraph gcp["Google Cloud — manlab02 / us-central1"]
      subgraph vpc["VPC dedicada del challenge"]
        nat["Cloud Router + Cloud NAT<br/>egress de nodos privados"]
        subgraph gke["GKE Autopilot regional — nodos privados"]
          gw["GKE Gateway API<br/>External Application Load Balancer<br/>HTTPS + certificado administrado"]
          nginx["Nginx Deployment<br/>reverse proxy"]
          api["quotes-api Deployment<br/>2 réplicas mínimas + HPA"]
          gw --> nginx --> api
        end
        psc["PSC consumer endpoint<br/>IP interna + DNS privado"]
      end
      sm["Secret Manager<br/>MongoDB URI"]
      mon["Cloud Logging + Cloud Monitoring<br/>Managed Prometheus, dashboard y alerta"]
    end
    atlas["MongoDB Atlas<br/>GCP us-central1 — pendiente de validar"]

    client --> gw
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

1. **Entrada pública:** GKE Gateway API con la clase gke-l7-global-external-managed crea el balanceador externo. El listener HTTPS y el certificado administrado deben configurarse después de disponer de un dominio y validación DNS.
2. **Proxy:** Nginx recibe el tráfico del Gateway y lo reenvía al Service interno quotes-api, conservando Host, X-Forwarded-For y X-Forwarded-Proto.
3. **API:** Node.js/Express se ejecuta en GKE Autopilot con dos réplicas mínimas, probes, límites de recursos y HPA.
4. **Base de datos:** MongoDB Atlas queda fuera de Kubernetes. La conexión privada objetivo usa un endpoint PSC consumidor en la VPC del challenge. El clúster Atlas, service attachment, DNS y conexión todavía deben verificarse.
5. **Secretos:** Secret Manager guarda el URI. El GKE Secret Manager add-on lo monta como archivo mediante SecretProviderClass; no se guarda el valor en Git ni en un Kubernetes Secret.
6. **Entrega:** GitHub Actions usa OIDC y Workload Identity Federation para publicar la imagen en Artifact Registry y aplicar Kustomize en GKE.
7. **Operación:** Cloud Logging recoge logs de GKE; Managed Prometheus y Cloud Monitoring proporcionan métricas, dashboard y alerta.

## Límites de red y seguridad

- Todos los recursos de infraestructura del challenge se crean en manlab02.
- La VPC es nueva e independiente; no se reutiliza ni modifica la Shared VPC host de otro proyecto.
- Los nodos GKE son privados. El endpoint de control plane permanece público en la configuración actual y debe protegerse con IAM y controles de acceso.
- Cloud NAT da egreso general a nodos privados. El tráfico hacia Atlas debe usar PSC y DNS privado, no NAT.
- No se almacenan claves JSON ni credenciales MongoDB en el repositorio.

## Cambios obligatorios para convertirlo en diagrama final

- Sustituir “pendiente” por el hostname/IP y estado reales.
- Confirmar el clúster Atlas GCP y su service attachment.
- Añadir el mapa/certificado administrado y hostname HTTPS real.
- Confirmar la configuración de DNS privado de Atlas.
- Actualizar el diagrama solo con recursos desplegados y verificados.

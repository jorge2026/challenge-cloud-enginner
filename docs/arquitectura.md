# Arquitectura — Kambista Cloud Engineer Challenge

> **Estado:** diseño objetivo versionado; todavía no es un diagrama as-built. Actualizar IP/hostname, estado de certificado y relaciones después del despliegue y las pruebas.

~~~mermaid
flowchart TB
    client["Internet / clientes"]
    gha["GitHub Actions<br/>OIDC + Workload Identity Federation"]
    ar["Artifact Registry<br/>quotes-api:sha-commit"]
    subgraph gcp["Google Cloud — manlab01 / us-central1"]
      subgraph vpc["VPC dedicada del challenge"]
        nat["Cloud Router + Cloud NAT<br/>egress de nodos privados"]
        subgraph gke["GKE Autopilot regional — nodos privados"]
          gw["GKE Gateway API<br/>External Application Load Balancer<br/>HTTP redirect → HTTPS"]
          nginx["Nginx Deployment<br/>reverse proxy"]
          api["quotes-api Deployment<br/>2 réplicas mínimas + HPA"]
          gw --> nginx --> api
        end
        psc["PSC consumer endpoint<br/>IP interna + Atlas PSC-aware SRV DNS"]
      end
      ip["IP global estática + SSL administrado por Google<br/>hostname dinámico sslip.io"]
      sm["Secret Manager<br/>MongoDB URI"]
      mon["Cloud Logging + Cloud Monitoring<br/>Managed Prometheus, dashboard y alerta"]
    end
    atlas["MongoDB Atlas Cluster01<br/>GCP CENTRAL_US / us-central1 · M10<br/>PSC port mapping pendiente"]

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

1. **Entrada pública:** GKE Gateway API con la clase gke-l7-global-external-managed crea el balanceador externo. Terraform reserva una IP global y un certificado SSL administrado por Google. El hostname se deriva de la IP usando sslip.io. El certificado debe llegar a estado ACTIVE y el Gateway a PROGRAMMED antes de declarar HTTPS operativo.
2. **Redirección:** el listener HTTP/80 usa una HTTPRoute con RequestRedirect hacia HTTPS.
3. **Proxy:** Nginx recibe el tráfico HTTPS ya terminado en el Gateway y lo reenvía al Service interno quotes-api, conservando Host, X-Forwarded-For y X-Forwarded-Proto.
4. **API:** Node.js/Express se ejecuta en GKE Autopilot con dos réplicas mínimas, probes, límites de recursos y HPA.
5. **Base de datos:** MongoDB Atlas queda fuera de Kubernetes. Se verificó el clúster existente Cluster01 (Dedicated M10, GCP CENTRAL_US / us-central1, MongoDB 9.0.7). La conexión privada objetivo usa PSC port mapping: un endpoint consumidor en la VPC independiente de manlab01 y el service attachment generado por Atlas. El endpoint service, forwarding rule, estado PSC y cadena de conexión privada todavía deben verificarse.
6. **Secretos:** Secret Manager guarda el URI. El GKE Secret Manager add-on lo monta como archivo mediante SecretProviderClass; no se guarda el valor en Git ni en un Kubernetes Secret.
7. **Entrega:** GitHub Actions usa OIDC y Workload Identity Federation para publicar la imagen en Artifact Registry y aplicar Kustomize en GKE.
8. **Operación:** Cloud Logging recoge logs de GKE; Managed Prometheus y Cloud Monitoring proporcionan métricas, dashboard y alerta.

## Límites de red y seguridad

- Todos los recursos de infraestructura del challenge se crean en manlab01.
- La VPC del challenge será independiente y nueva en manlab01/us-central1. La VPC preexistente vpc001 y sus subredes en us-east1, rutas, router y direcciones IP en uso quedan fuera del alcance y no se modificarán. La revisión de peerings y conectividad híbrida sigue pendiente antes de aprobar CIDR.
- Los nodos GKE son privados. El endpoint de control plane permanece público en la configuración actual y debe protegerse con IAM y controles de acceso.
- Cloud NAT da egreso general a nodos privados. El tráfico hacia Atlas debe usar PSC y DNS privado, no NAT.
- No se almacenan claves JSON ni credenciales MongoDB en el repositorio.

## Cambios obligatorios para convertirlo en diagrama final

- Sustituir “pendiente” por el hostname/IP y estado reales.
- Confirmar el clúster Atlas GCP y su service attachment.
- Verificar estado ACTIVE del certificado SSL y PROGRAMMED del Gateway.
- Confirmar la configuración de DNS privado de Atlas.
- Actualizar el diagrama solo con recursos desplegados y verificados.

# Arquitectura desplegada

**Estado:** servicio operativo en GCP. Validación realizada el 30/11/2026.

- URL: https://136.69.79.233.sslip.io
- Proyecto: manlab01
- Región: us-central1
- VPC/subred: vpc002 / subnet002
- Clúster: GKE Autopilot regional gke002
- Namespace: quotes

~~~mermaid
flowchart TB
  client["Internet / clientes"]
  subgraph gcp["Google Cloud · manlab01 · us-central1"]
    ip["IP global 136.69.79.233<br/>sslip.io · cert002 ACTIVE"]
    gw["GKE Gateway API<br/>External Application Load Balancer<br/>HTTP → HTTPS"]
    armor["Cloud Armor armor002<br/>OWASP CRS 4.22 · SQLi / XSS"]
    subgraph vpc["VPC vpc002 · subnet002"]
      subgraph gke["GKE Autopilot gke002 · nodos privados"]
        nginx["NGINX · 2 réplicas<br/>reverse proxy"]
        api["quotes-api · 2 réplicas<br/>Node.js / Express"]
        nginx --> api
      end
      psc["PSC consumidor<br/>psc002-endpoint · 10.40.0.2"]
    end
    sm["Secret Manager<br/>secret002 · montaje CSI"]
    ar["Artifact Registry<br/>registry002"]
    mon["Cloud Monitoring<br/>CPU · memoria · reinicios<br/>dashboard y alerta"]
  end
  atlas["MongoDB Atlas Cluster01<br/>GCP CENTRAL_US · M10"]
  gha["GitHub Actions<br/>OIDC + Workload Identity Federation"]

  client --> ip --> gw --> nginx
  armor -. "política aplicada al backend nginx" .-> nginx
  api --> psc --> atlas
  sm -. "URI montada como archivo" .-> api
  gha -->|"build y push"| ar
  ar -->|"pull de imagen"| api
  gha -->|"kubectl apply"| gke
  api -.-> mon
  nginx -.-> mon
~~~

## Flujo de solicitudes

1. El cliente accede a la IP pública mediante HTTPS. El certificado administrado por Google está ACTIVE y el Gateway reporta PROGRAMMED=True.
2. El balanceador externo redirige HTTP a HTTPS y envía el tráfico al backend NGINX.
3. Cloud Armor está asociado al backend service de NGINX mediante GCPBackendPolicy. La política WAF se evalúa en la infraestructura de Google antes de reenviar la solicitud al backend.
4. NGINX reenvía las solicitudes al Service interno quotes-api.
5. La API lee el URI privado desde Secret Manager mediante el CSI de GKE y se conecta a Atlas por PSC.
6. GitHub Actions construye la imagen, la publica en Artifact Registry y despliega los manifiestos en GKE usando Workload Identity Federation.
7. Cloud Monitoring recibe métricas de CPU, memoria y reinicios de contenedores.

## Estado comprobado

| Componente | Estado |
|---|---|
| Gateway quotes-gateway | PROGRAMMED=True |
| Certificado cert002 | ACTIVE |
| URL HTTPS | Responde |
| quotes-api | 2/2 réplicas Running en la última validación |
| NGINX | 2/2 réplicas Running en la última validación |
| MongoDB en /health | connected |
| PSC GCP | ACCEPTED |
| Endpoint Atlas | AVAILABLE |
| Cloud Armor GCPBackendPolicy | Attached=True |
| GitHub Actions | Ejecución 147: Success |

## Seguridad y límites

- Los nodos de GKE usan IP privada. El endpoint del plano de control está habilitado públicamente y se controla con IAM.
- El URI de MongoDB no se guarda en Git ni en manifiestos Kubernetes.
- Cloud Armor está configurado para rechazar con HTTP 403 las coincidencias de las reglas WAF SQLi/XSS, sensibilidad 1. La respuesta real y los falsos positivos deben comprobarse con pruebas y evidencia antes de afirmar efectividad frente a ataques.
- No se configuraron rate limiting, protección avanzada de bots ni Adaptive Protection.
- La VPC preexistente vpc001 no se modifica.
- MongoDB Atlas es externo a Terraform; su ciclo de vida y backups se gestionan por separado.

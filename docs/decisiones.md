# Decisiones técnicas — Cloud Platform

> Las decisiones describen el diseño seleccionado. Los componentes marcados como pendientes no deben presentarse como desplegados.

## 1. GKE Autopilot frente a Standard

**Decisión:** GKE Autopilot regional en us-central1, con identificador `gke002`.

**Motivo:** la API es pequeña y stateless. Autopilot reduce la carga operativa de gestionar node pools, upgrades y capacidad de nodos, permitiendo concentrarse en manifiestos, seguridad y despliegue.

**Trade-offs:**
- Menos control sobre nodos y configuración del plano de cómputo.
- Cobro según recursos solicitados por los Pods y componentes asociados.
- Un clúster regional y el balanceador externo generan costos continuos; se debe validar el presupuesto antes de provisionar.
- Standard podría dar mayor control de capacidad, pero requiere administrar node pools y su escalado.

## 2. MongoDB Atlas frente a MongoDB dentro de GKE

**Decisión:** MongoDB Atlas fuera del clúster, conectado desde GKE mediante GCP Private Service Connect.

**Motivo:** separar la base de datos con estado del ciclo de vida de la API y evitar administrar StatefulSet, PVC, backups, upgrades y recuperación de MongoDB dentro del clúster.

**Trade-offs:**
- Atlas puede añadir un costo de servicio independiente y requisitos de plan/región para PSC.
- El endpoint privado, service attachment, DNS y cadena de conexión deben configurarse y probarse.
- Atlas no es creado por Terraform en este repositorio.
- Los backups y la política de retención deben verificarse en Atlas y documentarse con la configuración real.

**Estado verificado:** el proyecto Atlas `challenge` contiene `Cluster01`, tipo Dedicated M10, proveedor GCP, región Atlas `CENTRAL_US` (Iowa / GCP `us-central1`), MongoDB 9.0.7 y no pausado. El acceso desde la integración Atlas fue exitoso.

**Estado verificado:** service attachment `projects/p-mqfn0qumkvd4sdrlmpoxea2i/regions/us-central1/serviceAttachments/sa-us-central1-6b0c715847499b6d2a7394f4`; endpoint service Atlas ID `6b0d1e01bddb1091308a82e5`; GCP forwarding rule `psc002-endpoint` con IP `10.40.0.2`; GCP PSC `ACCEPTED` (connection ID `142106629610405890`); Atlas endpoint group/interfaz `AVAILABLE`. El clúster `Cluster01` fue reinspeccionado y está `IDLE`.

**Pendiente:** obtener la URI SRV privada desde Atlas, cargarla en Secret Manager y validar DNS, TCP y operaciones MongoDB desde GKE.

## 3. Región y topología

**Decisión:** us-central1 para VPC, GKE, Artifact Registry y endpoint PSC consumidor.

**Motivo:** mantener los componentes de aplicación y el endpoint privado en una región común, simplificando latencia y operación.

**Trade-offs:** la región debe ser compatible con el clúster Atlas y sus capacidades PSC.

## 4. Red dedicada

**Decisión:** crear la VPC custom-mode independiente `vpc002` dentro de manlab01, con subnet regional `subnet002` y rangos secundarios separados para Pods y Services.

manlab01 ya contiene la VPC `vpc001` en us-east1, con subredes `10.37.0.0/24`, `10.37.2.0/24` y `10.37.3.0/24`, además del rango `10.37.1.0/24` reservado para VPC Peering. La nueva VPC no reutilizará ni modificará `vpc001`, sus rutas, el router `craws01` ni las IP públicas existentes.

**Direccionamiento:** los CIDR del archivo terraform.tfvars.example fueron contrastados con los rangos conocidos. Confirmar rutas corporativas, VPN, Interconnect y futuras conexiones antes de apply.

## 5. Exposición y Nginx

**Decisión:** GKE Gateway API con la clase `gke-l7-global-external-managed` y Nginx como reverse proxy interno delante de quotes-api.

**TLS:** Terraform reserva la IP global `ip002` y crea el certificado SSL administrado por Google `cert002`. GKE Gateway lo consume mediante `networking.gke.io/pre-shared-certs`. El hostname se genera con sslip.io.

**Trade-offs y pendientes:**
- La emisión del certificado depende de que el hostname resuelva a la IP global del balanceador y de que Google complete la validación.
- El certificado puede permanecer en PROVISIONING; no declarar HTTPS listo hasta verlo ACTIVE y validar curl.
- HTTP/80 se redirige a HTTPS/443 mediante HTTPRoute.
- El Gateway externo, la IP global y el certificado asociado pueden generar cargos.

## 6. Secretos e identidades

**Decisión:** Secret Manager con el add-on de GKE Secret Manager y Workload Identity para el ServiceAccount de Kubernetes `quotes/quotes-api`.

El URI de MongoDB se monta como archivo de solo lectura. El valor secreto no se gestiona en Terraform, YAML, GitHub Secrets ni en el repositorio.

GitHub Actions usa Workload Identity Federation y una cuenta de servicio dedicada `sa-deployer002`, sin claves JSON.

**Corrección de dependencia:** el módulo de identidad depende explícitamente del módulo GKE. El pool de Workload Identity de GKE debe existir antes de conceder al principal Kubernetes acceso a Secret Manager.

## 7. CI/CD

**Decisión:** GitHub Actions en la rama configurada `feature/kambista-platform`.

El workflow valida sintaxis y construye la imagen. La publicación y el despliegue se mantienen protegidos por la variable de repositorio `DEPLOY_ENABLED=true` hasta que GKE, Gateway, Artifact Registry, WIF, Secret Manager y la conectividad de Atlas estén listos.

La imagen se publica en Artifact Registry `registry002` con etiquetas sha-<commit> y latest. La rama de confianza debe coincidir con la condición OIDC de Terraform.

## 8. Observabilidad

**Decisión:** Cloud Logging nativo de GKE, Managed Prometheus y Cloud Monitoring.

El dashboard presenta CPU, memoria y reinicios de contenedores del namespace quotes. La política de alerta detecta reinicios repetidos.

**Corrección de configuración:** Autopilot requiere componentes de Monitoring explícitamente habilitados. La configuración activa métricas de sistema y workload utilizadas por el dashboard.

**Notificación:** Terraform crea un canal de correo `email-alerts002` usando la variable local `notification_email` (archivo `terraform.tfvars`, ignorado por Git) y lo asocia a la alerta de reinicios. El destinatario debe completar cualquier verificación que solicite Google y se debe probar una notificación real después del despliegue. Las series solo estarán disponibles cuando GKE y los workloads emitan telemetría.

## 9. Costos y créditos

El enunciado menciona USD 300 en créditos gratuitos para cuentas nuevas elegibles. El objetivo de gasto indicado es S/ 15 por día (referencia de S/ 450 por 30 días). La moneda de la cuenta de facturación aún no está confirmada y el usuario no tiene permisos de consulta sobre Billing; por tanto, no se debe crear un presupuesto con un importe o moneda asumidos. Confirmar moneda, permisos, saldo y estimación completa antes de crear GKE, NAT, Gateway, PSC y Atlas.

## 10. Seguridad perimetral y bonus

**Cloud Armor:** se incluye como bonus. Terraform crea la política global `armor002` con reglas WAF OWASP CRS 4.22 para SQLi y XSS a sensibilidad 1. Kubernetes la asocia al Service `nginx` mediante `GCPBackendPolicy/backend-security-002`. Verificar `Attached=True` y revisar falsos positivos tras el despliegue.

## 11. Fuera de alcance / fase 2

- Helm o GitOps con ArgoCD/Flux.
- Pruebas de carga con k6 y evidencia de HPA.
- Backups automatizados adicionales a los mecanismos contratados de Atlas.
- Canary deployments y multi-región.

No son requisitos mínimos para demostrar el flujo de punta a punta.

# Decisiones técnicas — Kambista Cloud Engineer Challenge

> Las decisiones describen el diseño seleccionado. Los componentes marcados como pendientes no deben presentarse como desplegados.

## 1. GKE Autopilot frente a Standard

**Decisión:** GKE Autopilot regional en us-central1.

**Motivo:** el reto contiene una API pequeña y stateless. Autopilot reduce la carga operativa de gestionar node pools, upgrades y capacidad de nodos, permitiendo concentrarse en manifiestos, seguridad y despliegue.

**Trade-offs:**
- Menos control sobre nodos y configuración del plano de cómputo.
- Cobro según recursos solicitados por los Pods y componentes asociados.
- Un clúster regional y el balanceador externo generan costos continuos; se debe validar el presupuesto antes de provisionar.
- Standard podría dar mayor control de capacidad, pero requiere administrar node pools y su escalado.

## 2. MongoDB Atlas frente a MongoDB dentro de GKE

**Decisión:** MongoDB Atlas fuera del clúster, con conectividad privada PSC como objetivo.

**Motivo:** separar la base de datos con estado del ciclo de vida de la API y evitar administrar StatefulSet, PVC, backups, upgrades y recuperación de MongoDB dentro del clúster del reto.

**Trade-offs:**
- Atlas puede añadir un costo de servicio independiente y requisitos de plan/región para PSC.
- El endpoint privado, service attachment, DNS y cadena de conexión deben configurarse y probarse.
- Atlas no es creado por Terraform en este repositorio.
- Los backups y la política de retención deben verificarse en Atlas y documentarse con la configuración real.

**Estado verificado:** el proyecto Atlas `challenge` contiene `Cluster01`, tipo Dedicated M10, proveedor GCP, región Atlas `CENTRAL_US` (Iowa / GCP `us-central1`), MongoDB 9.0.7 y no pausado. El acceso desde la integración Atlas fue exitoso.

**Condición pendiente:** crear el endpoint service GCP en Atlas con PSC port mapping habilitado, copiar el service attachment y conectarlo desde la VPC de manlab02. El endpoint service y su URI todavía no están creados.

## 3. Región y topología

**Decisión:** us-central1 para VPC, GKE, Artifact Registry y el endpoint PSC consumidor.

**Motivo:** mantener los componentes de aplicación y el endpoint privado en una región común, simplificando latencia y operación.

**Trade-offs:** la región debe ser compatible con el clúster Atlas y sus capacidades PSC. La elección no implica que el clúster Atlas ya exista en esa región.

## 4. Red dedicada

**Decisión:** crear una VPC custom-mode independiente dentro de manlab02, con una subred regional y rangos secundarios separados para Pods y Services.

manlab02 figura como proyecto de servicio asociado a manlab03. Esto no impide crear una VPC independiente en manlab02: Google documenta que las redes definidas en un proyecto de servicio son redes independientes y no se comparten con el host. El reto usará esa VPC independiente; no se conectará a la Shared VPC ni se modificará ningún recurso de manlab03. Referencia: https://cloud.google.com/vpc/docs/shared-vpc#standalone-vpc-networks.

**Direccionamiento:** los CIDR del archivo terraform.tfvars.example son ejemplos provisionales. No ejecutar apply hasta que los rangos estén aprobados para esta VPC independiente y se confirme que no se crearán peering o conexiones híbridas que introduzcan solapamientos.

## 5. Exposición y Nginx

**Decisión:** GKE Gateway API con la clase gke-l7-global-external-managed y Nginx como reverse proxy interno delante de quotes-api.

**TLS:** Terraform reserva una IP global y crea un recurso Google-managed Compute Engine SSL certificate. GKE Gateway lo consume mediante la opción networking.gke.io/pre-shared-certs del listener HTTPS. El hostname se genera con sslip.io usando la IP reservada, conforme a la alternativa de hostname dinámico contemplada por el reto.

**Trade-offs y pendientes:**
- La emisión del certificado depende de que el hostname resuelva a la IP global del balanceador y de que Google complete la validación.
- El certificado puede permanecer en PROVISIONING durante la reconciliación; no declarar HTTPS listo hasta verlo ACTIVE y validar curl.
- HTTP/80 se redirige a HTTPS/443 mediante HTTPRoute.
- El Gateway externo, la IP global y el certificado asociado pueden generar cargos.

## 6. Secretos e identidades

**Decisión:** Secret Manager con el add-on de GKE Secret Manager y Workload Identity para el ServiceAccount de Kubernetes quotes/quotes-api.

El URI de MongoDB se monta como archivo de solo lectura. El valor secreto no se gestiona en Terraform, YAML, GitHub Secrets ni en el repositorio.

GitHub Actions usa Workload Identity Federation y una cuenta de servicio dedicada, sin claves JSON.

**Pendiente:** revisar que los permisos efectivos sean mínimos y que la identidad de GitHub pueda desplegar únicamente lo necesario.

## 7. CI/CD

**Decisión:** GitHub Actions en feature/kambista-platform.

El workflow valida sintaxis y construye la imagen. La publicación y el despliegue se mantienen protegidos por la variable de repositorio DEPLOY_ENABLED=true hasta que GKE, GKE Gateway, Artifact Registry, WIF, Secret Manager y la conectividad de Atlas estén listos.

Las etiquetas de imagen son sha-<commit> y latest. La rama de confianza debe coincidir con la condición OIDC de Terraform.

## 8. Observabilidad

**Decisión:** Cloud Logging nativo de GKE, Managed Prometheus y Cloud Monitoring.

El dashboard propuesto presenta CPU, memoria y reinicios de contenedores del namespace quotes. La política de alerta detecta reinicios repetidos.

**Pendiente:** validar que las series aparezcan después del despliegue, configurar canal de notificación y probar el ciclo de alerta.

## 9. Costos y créditos

El enunciado menciona USD 300 en créditos gratuitos para cuentas nuevas elegibles. El documento interno finops-y-proteccion.md fija un objetivo de gasto más conservador de USD 30 para el horizonte del reto. No son el mismo concepto: se debe confirmar saldo, elegibilidad, facturación y estimación de recursos antes de crear GKE, NAT, Gateway, PSC y Atlas.

## 10. Fuera de alcance / fase 2

- Cloud Armor/WAF.
- Helm o GitOps con ArgoCD/Flux.
- Pruebas de carga con k6 y evidencia de HPA.
- Backups automatizados adicionales a los mecanismos contratados de Atlas.
- Canary deployments y multi-región.

No son requisitos mínimos para demostrar el flujo de punta a punta.

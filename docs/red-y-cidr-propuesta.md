# Diseño preliminar de red — Kambista Cloud Challenge

**Proyecto:** `manlab02`  
**Región:** `us-central1`  
**Estado:** propuesta lista para validación final; no desplegada.

manlab02 está asociado a manlab03 como proyecto de servicio de Shared VPC. Se usará una VPC independiente definida en manlab02, no una subred compartida. Google Cloud permite redes independientes en proyectos de servicio y estas no se comparten con el host. No se modifica manlab03. Referencia: https://cloud.google.com/vpc/docs/shared-vpc#standalone-vpc-networks.

## Objetivo

Crear una VPC dedicada exclusivamente al challenge. No conectar ni reutilizar redes preexistentes. El inventario inicial reportó cero VPC y cero subredes en el proyecto, pero los rangos propuestos deben validarse también contra redes conectadas, rangos de servicios y el modelo de conectividad elegido para MongoDB Atlas.

## Propuesta inicial de direccionamiento

| Elemento | CIDR propuesto | Estado |
|---|---|---|
| VPC subnet primaria | `10.40.0.0/20` | Provisional |
| GKE Pods secondary range | `10.48.0.0/18` | Provisional |
| GKE Services secondary range | `10.44.0.0/20` | Provisional |
| GKE control plane | `172.16.0.0/28` | Provisional |
| PSC endpoint | IP interna reservada dentro de la subred primaria | Por definir |

Los cuatro rangos propuestos no se solapan entre sí. El inventario consultado en manlab02 no mostró VPC, subredes, rutas, peerings, VPN ni Interconnect existentes. Antes del apply, confirmar que no se conectará esta VPC con rangos corporativos/híbridos que se solapen. PSC no establece VPC peering con la red productora de Atlas; se usa un endpoint consumidor en la subred del challenge.

## Componentes de red previstos

- VPC custom-mode dedicada.
- Subred regional en `us-central1`.
- Rangos secundarios para Pods y Services.
- Private Google Access, sujeto a necesidad de los workloads.
- Reglas de firewall de mínimo privilegio.
- Endpoint PSC consumidor para MongoDB Atlas, condicionado a compatibilidad regional y plan contratado.
- Usar la cadena SRV privada PSC-aware que genera Atlas; no crear una zona Cloud DNS manual salvo que las instrucciones específicas del endpoint lo requieran.
- Cloud NAT da egreso general a nodos privados si lo requieren; no participa en el camino de Atlas por PSC.

## Topología de tráfico

`Cliente → External Application Load Balancer administrado por GKE Gateway → Nginx Service → Nginx Pods → quotes-api Service → API Pods → PSC endpoint → Atlas Service Attachment → MongoDB Atlas`

Gateway API configura el balanceador y las rutas; no representa un salto adicional después del balanceador.

## Próximas validaciones

1. Confirmar los rangos CIDR corporativos y cualquier conectividad híbrida.
2. Confirmar el modelo exacto de endpoint PSC de Atlas en GCP.
3. Confirmar región, plan de Atlas y requisitos DNS.
4. Validar cuotas regionales de IPs, subredes, GKE y balanceador.
5. Aprobar direccionamiento antes de convertirlo en variables Terraform.

No ejecutar `terraform apply` con estos valores provisionales.

# Diseño preliminar de red — Kambista Cloud Challenge

**Proyecto:** `manlab01`  
**Región:** `us-central1`  
**Estado:** propuesta lista para validación final; no desplegada.

manlab01 ya contiene la VPC `vpc001` en `us-east1`. El inventario entregado muestra las subredes `10.37.0.0/24`, `10.37.2.0/24` y `10.37.3.0/24`, además de `10.37.1.0/24` reservado con propósito `VPC_PEERING`. También existe el Cloud Router `craws01` y dos direcciones IP externas en uso. El challenge creará una VPC independiente en `us-central1`; no reutilizará ni modificará esos recursos.

## Objetivo

Crear una VPC dedicada exclusivamente al challenge. No conectar ni reutilizar redes preexistentes. El inventario confirma recursos de red preexistentes en `us-east1`. Los rangos propuestos para el challenge no se solapan con los rangos `10.37.x.0/24` conocidos, pero siguen siendo provisionales hasta inspeccionar peerings, Cloud Router/NAT, rutas híbridas y rangos de servicios conectados.

## Propuesta inicial de direccionamiento

| Elemento | CIDR propuesto | Estado |
|---|---|---|
| VPC subnet primaria | `10.40.0.0/20` | Provisional |
| GKE Pods secondary range | `10.48.0.0/18` | Provisional |
| GKE Services secondary range | `10.44.0.0/20` | Provisional |
| GKE control plane | `172.16.0.0/28` | Provisional |
| PSC endpoint | IP interna reservada dentro de la subred primaria | Por definir |

Los cuatro rangos propuestos no se solapan entre sí ni con los rangos conocidos de `vpc001`. Se confirmó un peering de Private Services Access, sin rutas personalizadas importadas, y no se observaron VPN, Interconnect ni Cloud NAT. Antes del apply, completar la consulta de estado del Cloud Router (`gcloud compute routers get-status craws01 --region=us-east1 --project=manlab01`) y validar que no existan rangos corporativos externos que vayan a conectarse posteriormente. PSC de Atlas es una conexión independiente; no se debe confundir con el peering de Private Services Access existente.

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

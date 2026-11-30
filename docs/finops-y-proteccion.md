# FinOps y protección de recursos — Kambista Cloud Challenge

## Límites no negociables

1. No modificar, eliminar, importar ni reutilizar recursos preexistentes en `manlab01`, especialmente la VPC `vpc001`, sus subredes, rutas, Cloud Router/NAT y direcciones IP en uso.
2. No desplegar recursos facturables sin aprobación expresa.
3. No ejecutar `terraform apply` sin revisar el plan y su impacto.
4. No contratar MongoDB Atlas M10+ antes de confirmar costo total y compatibilidad de PSC.
5. No asumir que créditos promocionales equivalen a presupuesto recurrente.

## Presupuesto

- Objetivo indicado: USD 30 para el horizonte del reto.
- La arquitectura objetivo incluye GKE Autopilot regional, Load Balancer/Gateway, Artifact Registry, PSC y MongoDB Atlas.
- La viabilidad de Atlas M10+ y PSC frente al objetivo económico está pendiente de cotización.
- Evaluar costos de logging, direcciones IP, balanceador, Cloud Armor y egreso.

## Etiquetado

Los recursos nuevos deberán utilizar labels consistentes, por ejemplo:
- `project=kambista-challenge`
- `environment=challenge`
- `owner=jorge`
- `managed_by=terraform`

Validar previamente los nombres de labels permitidos por cada recurso.

## Billing Budgets

La consulta de presupuestos debe realizarse con el ID de cuenta de facturación verificado:
`01B960-2AD68B-1CBD8F`.

La API `billingbudgets.googleapis.com` fue habilitada durante el diagnóstico. No se ha confirmado todavía la existencia de presupuestos ni se ha creado uno nuevo.

## Aprobaciones

Antes de cualquier aprovisionamiento, presentar:
- Terraform plan completo.
- Lista de recursos nuevos y regiones.
- Estimación de costo.
- Riesgos y posibles dependencias.
- Confirmación de que no hay cambios o destrucciones de recursos existentes.

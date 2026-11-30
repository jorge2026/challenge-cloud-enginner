# FinOps y protección de recursos

## Límites no negociables

1. No modificar, eliminar, importar ni reutilizar recursos preexistentes en `manlab01`, especialmente la VPC `vpc001`, sus subredes, rutas, Cloud Router/NAT, peering y direcciones IP en uso.
2. No desplegar recursos facturables sin aprobación expresa.
3. No ejecutar `terraform apply` sin revisar el plan y su impacto.
4. No crear o cambiar recursos de MongoDB Atlas antes de confirmar costo total y compatibilidad de PSC.
5. No asumir que créditos promocionales equivalen a presupuesto recurrente.

## Presupuesto

- Objetivo indicado: USD 30 para el horizonte del ejercicio.
- La arquitectura objetivo incluye GKE Autopilot regional, Load Balancer/Gateway, Artifact Registry, PSC y MongoDB Atlas.
- La viabilidad de Atlas M10+ y PSC frente al objetivo económico debe cotizarse.
- Evaluar costos de logging, direcciones IP, balanceador, Cloud NAT, PSC y egreso.

## Convención de nombres y etiquetas

Los recursos GCP nuevos utilizan nombres secuenciales neutrales: `vpc002`, `subnet002`, `router002`, `nat002`, `gke002`, `registry002`, `psc002-ip`, `wif-pool002`, `sa-deployer002`, `secret002`, `ip002` y `cert002`.

Usar labels consistentes y neutrales, por ejemplo:
- `application=quotes-api`
- `environment=dev`
- `owner=platform`
- `managed_by=terraform`

No incluir nombres de clientes, marcas o nombres de proyectos comerciales en resource IDs, labels ni descripciones.

## Billing Budgets

La consulta de presupuestos debe realizarse con la cuenta de facturación autorizada. La API `billingbudgets.googleapis.com` fue habilitada durante el diagnóstico. No se ha confirmado todavía la existencia de presupuestos ni se ha creado uno nuevo.

## Aprobaciones

Antes de cualquier aprovisionamiento, presentar:
- Terraform plan completo.
- Lista de recursos nuevos y regiones.
- Estimación de costo.
- Riesgos y posibles dependencias.
- Confirmación de que no hay cambios o destrucciones de recursos existentes.

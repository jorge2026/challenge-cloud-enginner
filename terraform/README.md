# Terraform — Kambista Cloud Challenge

Este directorio contendrá la infraestructura como código del challenge.

## Reglas de seguridad

- Proyecto objetivo: `manlab02`.
- Región objetivo: `us-central1`.
- No administrar ni importar recursos preexistentes.
- Todos los recursos del reto tendrán nombres y labels propios.
- No ejecutar `terraform apply` ni crear recursos sin aprobación expresa.
- No almacenar archivos de estado, credenciales ni secretos en Git.
- Antes de aplicar: revisar `terraform plan`, confirmar que solo crea recursos nuevos y validar el costo.

## Estructura prevista

```text
terraform/
├── environments/challenge/
└── modules/
    ├── networking/
    ├── gke-autopilot/
    ├── artifact-registry/
    ├── iam-wif/
    ├── secret-manager/
    └── private-service-connect/
```

## Secuencia de trabajo

1. Validar cuotas, permisos, APIs y costos.
2. Confirmar rangos CIDR sin solapamiento.
3. Implementar y validar el módulo de networking.
4. Implementar módulos restantes de forma incremental.
5. Ejecutar `terraform fmt`, `terraform init -backend=false` y `terraform validate`.
6. Revisar el plan en una sesión aprobada antes de cualquier creación.

Este README no implica que se haya desplegado infraestructura.

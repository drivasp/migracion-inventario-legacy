# Migración de inventario_legacy

Migración de la base de datos `inventario_legacy` de MariaDB a Microsoft SQL Server y Oracle Database. Incluye las seis tablas, los 75 registros, los índices, la columna calculada, la vista, el procedimiento almacenado y los triggers.

| Carpeta | Contenido |
|---|---|
| `scripts/` | `01_inventario_legacy_sqlserver.sql` y `02_inventario_legacy_oracle.sql` |
| `diagramas/` | Diagramas entidad-relación generados desde cada base con SQL Server Management Studio y Oracle Data Modeler |
| `pruebas/` | Pruebas de la vista, el procedimiento, los triggers y las restricciones |
| `original/` | Script original de MariaDB |

## Cómo reproducir las bases

Los scripts eliminan la base o el esquema `inventario_legacy` si ya existe y lo crean de nuevo.

**SQL Server** (2016 SP1 o superior): abrir el script en SSMS y presionar F5, o ejecutar:

```
sqlcmd -S servidor -U usuario -I -b -f 65001 -i scripts/01_inventario_legacy_sqlserver.sql
```

**Oracle** (18c o superior): conectarse a la PDB como SYSTEM en SQL Developer y presionar F5, o ejecutar, con `NLS_LANG=.AL32UTF8`:

```
sqlplus system@//servidor:1521/FREEPDB1 @scripts/02_inventario_legacy_oracle.sql
```

Probado en Windows con SQL Server 2022 Developer (SSMS 22) y Oracle Database 26ai Free (SQL Developer 26.2).

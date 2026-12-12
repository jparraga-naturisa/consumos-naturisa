# Consumos Naturisa

Dashboards de consumos de Naturisa, publicados con GitHub Pages:

- **Consumos Insumos** — `consumos-insumos/consumos-insumos.html`
- **Consumos Combustible** — `consumos-combustible/consumos-combustible.html`

Se cambia de uno a otro con el selector de la barra superior. Cada dashboard lee su tabla
en D1 (`consumo_insumos` y `consumo_combustible`, base `naturisa-sap-movimientos`, vía el
worker `naturisa-proxy`).

## De dónde salen los datos

**Ya no se sube ningún Excel.** Desde el 2026-12-11 los movimientos de MB51 los baja solo
`C:\Scripts\Naturisa\sap-extractor` cada vez que alguien abre SAP, y el worker rederiva
estas dos tablas a partir de ellos:

```
SAP MB51 → extractor_mb51.py → sap_movimientos → /db/sap-movimientos/refrescar
                                                      ↓
                                        consumo_insumos + consumo_combustible
```

Los filtros que antes aplicaba el navegador al leer el Excel (almacenes `02`/`09` sin los
de laboratorio para insumos; los cinco materiales de diésel y el neteo de anulaciones para
combustible) viven ahora en `worker.js`. Están documentados en la sección 10-bis del
`LEEME.md` del extractor.

**No cargues filas a mano en esas dos tablas.** El refresco borra y reconstruye la ventana
desde SAP, así que cualquier cosa puesta a mano desaparece en la siguiente corrida. Lo que
haya que corregir, se corrige en SAP.

El histórico de enero a octubre de 2026 **sigue siendo el que cargó el Excel**:
`sap_movimientos` empieza el 1 de noviembre. El worker rechaza cualquier refresco anterior
a esa fecha justamente para no borrarlo.

## Correr en local

Requiere Python 3. Ejecutar el `.bat` de cada carpeta (o `python comun/server.py consumos-insumos/consumos-insumos.html 3001`). El servidor local hace de proxy hacia el worker y el gateway, y sirve los demás archivos del repositorio para que el selector de app funcione.

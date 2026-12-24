# Consumos Naturisa

Dashboards de consumos de Naturisa, publicados con GitHub Pages:

- **Consumos Insumos** — `consumos-insumos/consumos-insumos.html`
- **Consumos Combustible** — `consumos-combustible/consumos-combustible.html`
- **Control de Bodegas** — `control-bodegas/control-bodegas.html`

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

## Control de Bodegas

Cuadra el saldo de balanceado de cada bodega de producción. Dos pantallas:

1. **Saldos por bodega** — `SAP − (MURO + TOLVA + VOLEO + CONSUMO del día anterior)`. El
   saldo de SAP es el **de este momento** (el portal no lo da con fecha), así que este
   reporte es siempre el actual y no se puede pedir de un día pasado.
2. **Consumo por piscina** — lo que AP1 alimentó contra lo que SAP descargó. La pantalla
   va partida en dos mitades, y debajo, a lo ancho, el detalle.

   - **Izquierda: la finca elegida, día a día.** Atada por la **orden de control**, una
     finca a la vez. El **selector de finca va dentro de la propia tabla**, en su título, no
     en la barra de filtros: es lo que esa mitad muestra, y así no se confunde con los
     filtros que afectan a toda la pantalla. Como la tabla se repinta entera, la finca
     elegida se guarda en `fincaElegida` y el `<select>` se arma en cada pintado; un valor
     dejado en el elemento se perdería. Un clic en un día deja el detalle de abajo en ese día.
   - **Derecha: todas las fincas, día a día.** Es el cuadre global del rango. Un día que no
     cuadra se despliega y dice **qué fincas** lo descuadran; un clic en una de ellas la
     carga en la mitad izquierda con su detalle por piscina.
   - **Abajo: el detalle** de la finca elegida, por piscina, ciclo, orden, documento y
     producto.

   Las dos mitades atan por caminos distintos a propósito. La izquierda pasa por el ciclo y
   la orden de control, que es lo que permite bajar a la piscina. La derecha ata sólo por
   **bodega y día**, sin tocar el catálogo de ciclos (45.000 registros), y por eso el cuadre
   de las 27 fincas de un mes sale en unos 10 segundos. Si alguna vez discrepan, la
   diferencia son órdenes que SAP usó y AP1 no tiene mapeadas.

   Una finca por consulta **en el detalle** es deliberado: así un mes entero se resuelve en
   unos 4 segundos, con una sola petición a AP1 por finca (el reporte acepta
   `initDate`/`endDate` y trae `assignedDate` en cada fila; también acepta varias fincas en
   la misma llamada, que es como se arma el cuadre global). Bajar a la piscina de las 27
   fincas por un mes es muchísimo tráfico y casi nunca se mira más de una. Los días que D1 todavía no ha bajado van marcados **sin bajar
   de SAP**, para no confundirlos con un faltante.

### El puente con SAP es la orden de control

```
AP1 /report/consumptions  ->  cycleCode             "RN-0011-0049"
AP1 /cycles               ->  controlOrderDocument  "200000000859"
SAP sap_movimientos       ->  orden                 "200000000859"
```

Dos caminos que **parecen** servir y no sirven: el campo `order` del reporte de consumos
vale `454` para la piscina `A1-0454` (es el número de piscina), y el catálogo
`control_order` de Data Maestra va por detrás de la realidad — el 22/12/2026 le faltaba
justo esa orden, que AP1 ya mostraba y SAP usaba desde el 19.

Los ciclos se piden con `status=PRODUCCION` (1.046 filas, 3,9 MB); pedirlos todos son
45.179 y **190 MB**. Los que falten se piden uno a uno con `cycleCodes`, que sí filtra.

### La fecha es la local, no la de UTC

`new Date().toISOString()` da la fecha **en UTC**, que en Ecuador (UTC-5) va un día por
delante a partir de las 19:00. El tablero acababa pidiéndole a AP1 el día de mañana, que
no existe: muro, tolva y voleo salían en cero y la diferencia era el saldo entero. Por eso
`iso()` se arma con `getFullYear/getMonth/getDate`, que son locales. (En
`consumos-combustible` queda un `toISOString` con el mismo riesgo, en el tope del selector
de año; en `consumos-insumos` sólo afecta al nombre del archivo que se descarga.)

### El consumo se suma sólo hasta las 23:30

La columna muestra **siempre el consumo del día anterior**: si hoy es 22, el consumo del
21. Hasta las **23:30** ese consumo sigue contado como existencia en SAP, así que hay que
sumarlo para cuadrar. A las 23:30 se va a SAP, el saldo ya lo tiene descontado, y a partir
de ahí la diferencia pasa a ser **SAP − (MURO + TOLVA + VOLEO)**; la columna se sigue
viendo, pero no entra en la resta, y el tablero lo dice en una nota. Pasada la medianoche
el día anterior es otro y todo vuelve a empezar.

No vale corregirlo sumando el consumo de hoy en lugar del de ayer: el consumo de hoy
incluye el voleo de hoy, que ya va en su propia columna, y se contaría dos veces.

### Lo que falla se ve

Una finca cuya consulta falle salía en cero, y en cero su diferencia es todo su saldo: el
total parecía normal y era falso. Ahora `api()` reintenta cuatro veces, con espera
creciente, lo que es pasajero (429, 5xx, cortes de red), y lo que aun así falle sale en un
aviso rojo arriba, con la diferencia total marcada **INCOMPLETA**.

### La ruta del servidor va sin la parte de la consulta

`comun/server.py` comparaba `self.path` con `'/'` para servir la página. Con eso,
`/?vista=piscinas` no era `'/'` y la página salía **404 en blanco**: cualquier enlace con
parámetros quedaba roto en los tres tableros. Ahora compara la ruta sin el `?`; la consulta
completa se sigue reenviando al gateway y al worker, que sí la necesitan.

### La clave de D1 no va en el HTML

`/db/sap-movimientos` está protegido con `DB_API_KEY`, a diferencia de las demás tablas,
que se leen sin clave. Como este repositorio se publica, la clave **no** se incrusta en el
HTML: la pone `comun/server.py`, leyéndola de la variable de entorno `DB_API_KEY` o de un
archivo `.db_api_key` junto al código (ignorado por git). Por eso este tablero necesita el
servidor local; en GitHub Pages se queda sin el lado de SAP.

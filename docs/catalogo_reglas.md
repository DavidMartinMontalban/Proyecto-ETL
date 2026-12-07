# Catálogo de reglas de calidad

Cada regla lleva un ID fijo (R01, R02…) que se usa igual en el código de silver, en la cuarentena (columna `motivo`) y en la memoria.

- **Dimensiones:** completitud, validez, unicidad, consistencia, exactitud, actualidad.
- **Acciones:** *corregir* (se arregla con seguridad), *marcar* (se conserva y se añade un indicador), *cuarentena* (se aparta a `silver_<entidad>_cuarentena` con `motivo` y fecha de ingesta) o *control* (comprobación con `assert` que detiene el notebook si no se cumple).
- **Cifras:** salen de `02a_perfilado_ayuntamiento` (tabla `perfilado_bronze` y sección 2 del notebook) y, las marcadas con «(03a)», de la construcción de silver en `03a_silver_ayuntamiento`.
- **Reparto:** Ayuntamiento R01–R29 (José Juan) · Airbnb e INE R30–R59 (David).

**Resultado de 03a:** `silver_distritos` 21 filas · `silver_barrios` 131 · `silver_poblacion` 1.179 · `silver_licencias_vut` 1.031 · `silver_festivos` 42. Las cinco tablas de cuarentena quedan con 0 filas.

---

## Sección Ayuntamiento (R01–R29)

### `bronze_distritos` (21 filas) → `silver_distritos`

| ID | tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R01 | distritos.AREA | Coma decimal y muchos decimales (`20194322,990499999…`): 0 % convertible a número (21 de 21) | Cambiar la coma por punto y convertir a `double` (columna `area_m2`). (03a): 21 de 21 convertidas | Validez | Corregir |
| R02 | distritos.COD_DIS_TX | Código de distrito en texto (`03`) junto a `COD_DIS` numérico (`3`): dos formas del mismo código | Usar el código de dos cifras como `cod_distrito` y derivar `cudis` = `28079` + `cod_distrito` (texto, p. ej. `2807903`; clave de cruce con el INE) | Consistencia | Corregir |
| R03 | distritos.NOMBRE | Nombres con guion y espacios (`Fuencarral - El Pardo`, `San Blas - Canillejas`, `Moncloa - Aravaca`) que no coinciden con otras fuentes | Crear `nombre_norm`: minúsculas, sin «Distrito de», guion sin espacios, espacios colapsados, sin tildes (función `nombre_norm` en 03a, que procede de `limpia2` de 02a, apartado 3.9). (03a): 21 nombres normalizados distintos | Consistencia | Corregir |
| R04 | distritos.COD_DIS_TX | Debe haber una fila por distrito (21 filas, 21 códigos distintos) | Comprobar unicidad del código; si se repite, se queda la carga más reciente y la sobrante va a cuarentena (`R04_distrito_duplicado`). (03a): 0 casos | Unicidad | Cuarentena |

### `bronze_poblacion` (1.179 filas = 131 barrios × 9 fechas) → `silver_barrios` y `silver_poblacion`

| ID | tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R05 | poblacion.num_personas (y `_hombres`, `_mujeres`) | Punto de millares (`23.410`): 1.178 de 1.179 filas en `num_personas`, 1.150 en `_hombres` y 1.152 en `_mujeres`. El resto de valores no lleva punto (por ejemplo `1455`, hombres de Atocha) | Quitar el punto y convertir a entero | Validez | Corregir |
| R06 | poblacion.num_personas | Valor que sigue sin convertirse a entero después de R05 | Apartar la fila a cuarentena (`R06_num_personas_no_numerico`). En `_hombres` y `_mujeres` un valor no convertible se detecta en R13. (03a): 0 casos | Validez | Cuarentena |
| R07 | poblacion.distrito | Espacio inicial en el nombre (` Latina`, ` Centro`): 1.179 de 1.179 filas | `trim` | Consistencia | Corregir |
| R08 | poblacion.cod_distrito | Código sin ceros a la izquierda (`1`, `2`), distinto del código de dos cifras del maestro | Rellenar con ceros hasta dos cifras | Consistencia | Corregir |
| R09 | poblacion.fecha | Fecha en texto español (`1 de enero de 2026`); 9 valores distintos, de 2018 a 2026, todos «1 de enero», con 131 filas cada uno | Convertir a `date` con un mapa de meses en español; si no se convierte, cuarentena (`R09_fecha_invalida`). (03a): 0 casos | Validez | Corregir |
| R10 | poblacion.barrio | 1 fila con nombre erróneo: `cod_barrio` 101 (Latina), fecha 1 de enero de 2025, aparece como «Los Jerónimos» en vez de «Los Cármenes». Efecto: «Los Jerónimos» tiene 2 códigos y «Los Cármenes» solo 8 años de 9 | Asignar el nombre por `cod_barrio` (el más frecuente de cada código) en `silver_barrios`; `silver_poblacion` toma el nombre de ahí | Exactitud | Corregir |
| R11 | poblacion.cod_barrio + fecha | Clave de negocio: se esperan 1.179 = 131 × 9 combinaciones únicas | Deduplicar por clave quedándose con la última carga; el resto a cuarentena (`R11_barrio_fecha_duplicado`). (03a): 0 casos, 1.179 combinaciones únicas | Unicidad | Cuarentena |
| R12 | poblacion.cod_distrito y cod_barrio | El distrito debe existir en `silver_distritos` y el barrio en `silver_barrios` | Anti-join con el maestro. En `silver_barrios`: `R12_distrito_inexistente`; en `silver_poblacion`: `R12_barrio_inexistente`. (03a): 0 casos en ambas | Consistencia | Cuarentena |
| R13 | poblacion.num_personas_hombres + `_mujeres` | El total debe ser la suma de hombres y mujeres (ejemplo del bronze: 23.410 = 11.320 + 12.090) | Comparar tras R05; si no coincide (o falta alguno de los dos) la fila va a cuarentena (`R13_suma_sexos_distinta`) y la restricción Delta `suma_sexos` protege la tabla. (03a): 0 casos | Consistencia | Cuarentena |

### `bronze_licencias_vut` (1.031 filas) → `silver_licencias_vut`

| ID | tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R14 | licencias.COD_NDP | No es clave: 869 distintos en 1.031 filas, 109 valores repetidos que afectan a 271 filas; 98 combinaciones NDP + planta + dirección repetidas. Son licencias distintas en el mismo edificio y planta | No deduplicar. Añadir el indicador `ndp_repetido`. (03a): 271 filas marcadas | Unicidad | Marcar |
| R15 | licencias.EXPEDIENTE_LU | Es la clave real: 1.031 valores únicos tras `trim`. 4 llevan espacio inicial (` 220/2022/00147`) | `trim` y usarla como clave de negocio (`expediente_lu`); si se repitiera, se queda la carga más reciente y el resto a cuarentena (`R15_expediente_duplicado`). (03a): 0 casos | Unicidad | Corregir |
| R16 | licencias.DISTRITO | 70 valores distintos para 21 distritos: prefijo `Distrito de`, espacios de relleno y guion sin espacios (`Fuencarral-El Pardo`) frente al maestro (`Fuencarral - El Pardo`) | Normalizar con `nombre_norm` (misma función que R03): 70 pasan a 21 y 0 filas quedan sin cruce. Se guardan `cod_distrito` y `cudis` | Consistencia | Corregir |
| R17 | licencias.DISTRITO | Valor que no cruza con `silver_distritos` tras R16 | Anti-join con el maestro; sin cruce → cuarentena (`R17_distrito_sin_cruce`). (03a): 0 casos; los 21 distritos tienen licencias | Consistencia | Cuarentena |
| R18 | licencias.PLANTA | 44 valores con variantes de mayúsculas (`BAJA` 756 / `Baja` 115) | Pasar a mayúsculas, `trim` y colapsar espacios: 44 pasan a 32 | Consistencia | Corregir |
| R19 | licencias.DIRECCION | Espacios de relleno y dobles (`CALLE BLASCO DE GARAY  16`): 253 filas | `trim` y colapsar espacios repetidos | Consistencia | Corregir |
| R20 | licencias.EXPEDIENTE_LF, DECRETO_LF, RESOLUCION_LF | Vacías en 154 filas (14,94 %): licencias sin segunda resolución | Conservar la fila y añadir el indicador `sin_segunda_resolucion`; las columnas vacías pasan a `null`. La restricción `segunda_resolucion_coherente` lo protege | Completitud | Marcar |
| R21 | licencias.RESOLUCION_LU, DECRETO_LF | Fechas con hora (`2023-11-16 00:00:00`): 1.031 en `RESOLUCION_LU` y 877 en `DECRETO_LF` (las otras 154 están vacías) | Convertir a `date` | Validez | Corregir |
| R22 | licencias.UNIDADES_VUT | Número guardado como texto | Convertir a entero; valor no numérico o menor que 1 → cuarentena (`R22_unidades_invalidas`). (03a): 0 casos | Validez | Cuarentena |

### `bronze_calendario_laboral` (3 ficheros `.ics`, 682 líneas) → `silver_festivos`

| ID | tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R23 | calendario.value | Una línea de texto por fila y sin número de línea: la fecha (`DTSTART`) y el nombre (`SUMMARY`) están en filas distintas | Reconstruir un registro por evento (42 `VEVENT` = 3 ficheros × 14): cada `BEGIN:VEVENT` abre un evento y su `DTSTART` y `SUMMARY` son los que van hasta el siguiente. Evento sin una fecha y un nombre → cuarentena (`R23_evento_incompleto`). Método pendiente de confirmar con David | Validez | Corregir |
| R24 | calendario.DTSTART | Dos formatos: con hora en 2024 y 2025 (`DTSTART:20240101T000000`, 28 líneas) y solo fecha en 2026 (`DTSTART;VALUE=DATE:20260815`, 14 líneas) | Extraer los 8 dígitos y convertir a `date`; si no es válida, cuarentena (`R24_fecha_invalida`). (03a): 0 casos | Validez | Corregir |
| R25 | calendario.SUMMARY | Nombre del festivo con posibles espacios o vacío: 0 vacíos y 0 con espacios sobrantes | `trim`; vacío → cuarentena (`R25_nombre_vacio`). (03a): 0 casos | Completitud | Cuarentena |
| R26 | calendario (fecha) | Fecha repetida tras reconstruir los eventos: 42 fechas distintas en 42 eventos | Deduplicar por fecha; el resto a cuarentena (`R26_fecha_duplicada`). (03a): 0 casos | Unicidad | Cuarentena |
| R27 | calendario (festivos por año) | Se esperan 14 festivos por año (2024, 2025, 2026): 14 + 14 + 14 = 42 | Control con `assert` en la construcción: si un año no tiene 14, el notebook falla. (03a): 14, 14 y 14 | Completitud | Control |
| R28 | calendario.SUMMARY (2026-04-03) | En el fichero de 2026, el 3 de abril viene con el nombre «Jueves Santo» (igual que el 2 de abril) y debería ser «Viernes Santo». Detectado al revisar los 42 pares fecha–nombre | No se corrige: la silver mantiene el nombre del origen y el cruce previsto es por `fecha`, que es correcta. Pendiente de decisión de David | Exactitud | Pendiente |

R29 queda reservada para reglas nuevas.

---

## Motivos de cuarentena (para `05_reproceso_cuarentena`)

Las tablas de cuarentena guardan las columnas del bronze, `motivo` e `_ingest_ts` (fecha del apartado), salvo `silver_barrios_cuarentena` (`cod_barrio`, `barrio`, `cod_distrito`) y `silver_festivos_cuarentena` (`_source_file`, `n_evento`, `dtstart`, `summary`), porque en ambas la fila de silver se construye a partir de varias de bronze.

| Tabla de cuarentena | Motivos |
|---|---|
| `silver_distritos_cuarentena` | `R04_distrito_duplicado` |
| `silver_barrios_cuarentena` | `R12_distrito_inexistente` |
| `silver_poblacion_cuarentena` | `R06_num_personas_no_numerico`, `R09_fecha_invalida`, `R12_barrio_inexistente`, `R11_barrio_fecha_duplicado`, `R13_suma_sexos_distinta` |
| `silver_licencias_vut_cuarentena` | `R15_expediente_duplicado`, `R17_distrito_sin_cruce`, `R22_unidades_invalidas` |
| `silver_festivos_cuarentena` | `R23_evento_incompleto`, `R24_fecha_invalida`, `R25_nombre_vacio`, `R26_fecha_duplicada` |

---

## Puntos abiertos con David

- **R23:** confirmar el método de emparejado de `DTSTART` y `SUMMARY` (por bloque `VEVENT`). Alternativa más robusta: guardar el número de línea en `01a`.
- **R28:** decidir si se corrige el «Jueves Santo» del 3 de abril de 2026 con una regla explícita.
- **R02:** confirmar que `cudis` se guarda como texto (`28079` + código de distrito) y que `area_m2` está en metros cuadrados (Centro ≈ 5,2 km²).

---

## Sección Airbnb e INE (R30–R59)

_Pendiente de David._

---

## Observaciones de la extracción (01a), sin regla propia

- Las columnas del bronze se guardan como texto; el tipado se hace en silver con las reglas anteriores.
- El fichero `calendario_2025.ics` trae BOM al inicio. Se tuvo en cuenta en la extracción y el perfilado no encuentra líneas con BOM (0).
- La columna `DECRETO  LF` (dos espacios) de las licencias se renombró a `DECRETO_LF` al cargar el bronze.
- En las licencias los nombres LU y LF están cruzados respecto a su contenido: `DECRETO_LU` y `RESOLUCION_LF` son texto (`Conceder`), y las fechas son `RESOLUCION_LU` y `DECRETO_LF`. En silver se mantienen los nombres originales en minúsculas.
- Columnas constantes que no pasan a silver (siguen en bronze): `cod_municipio` y `municipio` en población (`28079` y Madrid) y `TIPO` en licencias (`VIVIENDAS DE USO TURÍSTICO`).

# Catálogo de reglas de calidad

Cada regla lleva un ID fijo (R01, R02…) que se usará igual en el código de silver, en la cuarentena (columna `motivo`) y en la memoria.

- **Dimensiones:** completitud, validez, unicidad, consistencia, exactitud, actualidad.
- **Acciones:** *corregir* (se arregla con seguridad), *marcar* (se conserva y se añade un indicador) o *cuarentena* (se aparta a `silver_<entidad>_cuarentena` con `motivo` y fecha de ingesta).
- **Cifras:** salen de `02a_perfilado_ayuntamiento` (tabla `perfilado_bronze` y sección 2 del notebook). "Por medir en 03a" significa que la regla protege un caso que aún no se ha contado.
- **Reparto:** Ayuntamiento R01–R29 (José Juan) · Airbnb e INE R30–R59 (David).

---

## Sección Ayuntamiento (R01–R29)

### `bronze_distritos` (21 filas) → `silver_distritos`

| ID | tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R01 | distritos.AREA | Coma decimal y muchos decimales (`20194322,990499999…`): 0 % convertible a número (21 de 21) | Cambiar la coma por punto y convertir a `double` | Validez | Corregir |
| R02 | distritos.COD_DIS_TX | Código de distrito en texto (`03`) junto a `COD_DIS` numérico (`3`): dos formas del mismo código | Usar el código de dos cifras como `cod_distrito` y derivar `CUDIS = 28079 + distrito` (clave de cruce con el INE) | Consistencia | Corregir |
| R03 | distritos.NOMBRE | Nombres con guion y espacios (`Fuencarral - El Pardo`, `San Blas - Canillejas`, `Moncloa - Aravaca`) que no coinciden con otras fuentes | Crear `nombre_norm`: minúsculas, guion sin espacios, espacios colapsados, sin tildes (función `limpia2` de 02a, apartado 3.9) | Consistencia | Corregir |
| R04 | distritos.COD_DIS_TX | Debe haber una fila por distrito (21 filas, 21 códigos distintos) | Comprobar unicidad del código; si se repite, la fila sobrante va a cuarentena (0 casos medidos) | Unicidad | Cuarentena |

### `bronze_poblacion` (1.179 filas = 131 barrios × 9 fechas) → `silver_barrios` y `silver_poblacion`

| ID | tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R05 | poblacion.num_personas (y `_hombres`, `_mujeres`) | Punto de millares (`23.410`): 1.178 de 1.179 filas en `num_personas`; la restante tiene 3 cifras o menos. Mismo formato en hombres y mujeres | Quitar el punto y convertir a entero | Validez | Corregir |
| R06 | poblacion.num_personas (y `_hombres`, `_mujeres`) | Valor que sigue sin convertirse a entero después de R05 | Apartar la fila con `motivo` (por medir en 03a) | Validez | Cuarentena |
| R07 | poblacion.distrito | Espacio inicial en el nombre (` Latina`, ` Centro`) | `trim` | Consistencia | Corregir |
| R08 | poblacion.cod_distrito | Código sin ceros a la izquierda (`1`, `2`), distinto del código de dos cifras del maestro | Rellenar con ceros hasta dos cifras | Consistencia | Corregir |
| R09 | poblacion.fecha | Fecha en texto español (`1 de enero de 2026`); 9 valores distintos, de 2018 a 2026 | Convertir a `date` con un mapa de meses en español | Validez | Corregir |
| R10 | poblacion.barrio | 1 fila con nombre erróneo: `cod_barrio` 101 (Latina), fecha 1 de enero de 2025, aparece como "Los Jerónimos" en vez de "Los Cármenes". Efecto: "Los Jerónimos" tiene 2 códigos y "Los Cármenes" solo 8 años de 9 | Asignar el nombre por `cod_barrio` (el más frecuente de cada código) | Exactitud | Corregir |
| R11 | poblacion.cod_barrio + fecha | Clave de negocio: se esperan 1.179 = 131 × 9 combinaciones únicas | Deduplicar por clave quedándose con la última carga; el resto a cuarentena (por medir en 03a) | Unicidad | Cuarentena |
| R12 | poblacion.cod_distrito | Debe existir en `silver_distritos` | Anti-join con el maestro; sin cruce → cuarentena (por medir en 03a) | Consistencia | Cuarentena |
| R13 | poblacion.num_personas_hombres + `_mujeres` | El total debería ser la suma de hombres y mujeres (ejemplo del bronze: 23.410 = 11.320 + 12.090) | Comparar tras R05 y añadir indicador si no coincide (por medir en 03a) | Consistencia | Marcar |

### `bronze_licencias_vut` (1.031 filas) → `silver_licencias_vut`

| ID | tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R14 | licencias.COD_NDP | No es clave: 869 distintos en 1.031 filas, 109 valores repetidos que afectan a 271 filas; 98 combinaciones NDP + planta + dirección repetidas. Son licencias distintas en el mismo edificio y planta | No deduplicar. Añadir el indicador `ndp_repetido` | Unicidad | Marcar |
| R15 | licencias.EXPEDIENTE_LU | Es la clave real (valores únicos). Algunos llevan espacio inicial (` 220/2022/00147`) | `trim` y usarla como clave de negocio; si se repitiera, deduplicar exactos y apartar el resto | Unicidad | Corregir |
| R16 | licencias.DISTRITO | 70 valores distintos para 21 distritos: prefijo `Distrito de`, espacios de relleno y guion sin espacios (`Fuencarral-El Pardo`) frente al maestro (`Fuencarral - El Pardo`) | Normalizar con `limpia2` (misma función que R03): 70 pasan a 21 y 0 filas quedan sin cruce | Consistencia | Corregir |
| R17 | licencias.DISTRITO | Valor que no cruza con `silver_distritos` tras R16 (0 filas medidas) | Anti-join con el maestro; sin cruce → cuarentena | Consistencia | Cuarentena |
| R18 | licencias.PLANTA | 44 valores con variantes de mayúsculas (`BAJA` 756 / `Baja` 115) | Pasar a mayúsculas, `trim` y colapsar espacios | Consistencia | Corregir |
| R19 | licencias.DIRECCION | Espacios de relleno y dobles (`CALLE BLASCO DE GARAY  16`) | `trim` y colapsar espacios repetidos | Consistencia | Corregir |
| R20 | licencias.EXPEDIENTE_LF, DECRETO_LF, RESOLUCION_LF | Vacías en 154 filas (14,94 %): licencias sin segunda resolución | Conservar la fila y añadir el indicador `sin_segunda_resolucion` | Completitud | Marcar |
| R21 | licencias.RESOLUCION_LU, DECRETO_LF | Fechas con hora (`2023-11-16 00:00:00`) | Convertir a `date` | Validez | Corregir |
| R22 | licencias.UNIDADES_VUT | Número guardado como texto | Convertir a entero; valor no numérico o menor que 1 → cuarentena (por medir en 03a) | Validez | Cuarentena |

### `bronze_calendario_laboral` (3 ficheros `.ics`, 682 líneas) → `silver_festivos`

| ID | tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R23 | calendario.value | Una línea de texto por fila: la fecha (`DTSTART`) y el nombre (`SUMMARY`) están en filas distintas | Reconstruir un registro por evento (42 `VEVENT` = 3 ficheros × 14). El método de emparejado se acuerda con David | Validez | Corregir |
| R24 | calendario.DTSTART | Fecha en formato iCalendar (`20240101T000000`) | Extraer los 8 dígitos y convertir a `date` | Validez | Corregir |
| R25 | calendario.SUMMARY | Nombre del festivo con posibles espacios o vacío | `trim`; vacío → cuarentena (por medir en 03a) | Completitud | Cuarentena |
| R26 | calendario (fecha) | Fecha repetida tras reconstruir los eventos | Deduplicar por fecha; el resto a cuarentena (por medir en 03a) | Unicidad | Cuarentena |
| R27 | calendario (festivos por año) | Se esperan 14 festivos por año (2024, 2025, 2026): 14 + 14 + 14 = 42 | Control tras silver: si un año no tiene 14, se avisa | Completitud | Marcar |

R28 y R29 quedan reservadas para reglas nuevas que aparezcan en `03a_silver_ayuntamiento`.

---

## Sección Airbnb e INE (R30–R59)

_Pendiente de David._

---

## Observaciones de la extracción (01a), sin regla propia

- Las columnas del bronze se guardan como texto; el tipado se hace en silver con las reglas anteriores.
- El fichero `calendario_2025.ics` trae BOM al inicio. Se tuvo en cuenta en la extracción y el perfilado no encuentra líneas con BOM (0).
- La columna `DECRETO  LF` (dos espacios) de las licencias se renombró a `DECRETO_LF` al cargar el bronze.

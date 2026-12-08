## Catálogo de reglas de calidad
 
- **Dimensiones:** completitud, validez, unicidad, consistencia, integridad referencial, exactitud.
- **Acciones:** *Corregir* (se arregla con seguridad) · *Marcar* (se conserva y se añade un indicador) · *Cuarentena* (se aparta a `silver_<entidad>_cuarentena` con `motivo` y fecha de ingesta) · *Enriquecer* (se añade una clave o un dato de otra fuente) · *Control* (`assert` que detiene el notebook si no se cumple).
 
| Dimensión | Total |
|---|---|
| Completitud | 5 |
| Validez | 20 |
| Unicidad | 7 |
| Consistencia | 13 |
| Integridad referencial | 5 |
| Exactitud | 5 |
| **Total** | **55** |
 
---
 
### Ayuntamiento (R01–R29)
 
#### `bronze_distritos` (21 filas) → `silver_distritos`
 
| ID | Tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R01 | distritos.AREA | Coma decimal: 0 % convertible a número (21 de 21) | Coma → punto y `double` (`area_m2`) | Validez | Corregir |
| R02 | distritos.COD_DIS, COD_DIS_TX | El mismo código en dos formatos (`3` y `03`) | `cod_distrito` de 2 cifras y `cudis` = `28079` + código | Consistencia | Corregir |
| R03 | distritos.NOMBRE | Nombres escritos distinto entre fuentes (`Fuencarral - El Pardo` / `Distrito de Fuencarral-El Pardo`) | `nombre_norm` como clave de cruce (minúsculas, sin «Distrito de», guion sin espacios, sin tildes) | Consistencia | Corregir |
| R04 | distritos.COD_DIS_TX | Clave: 21 filas y 21 códigos | Una fila por distrito; repetido → cuarentena | Unicidad | Cuarentena |
 
#### `bronze_poblacion` (1.179 filas = 131 barrios × 9 fechas) → `silver_barrios` y `silver_poblacion`
 
| ID | Tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R05 | poblacion.num_personas, _hombres, _mujeres | Punto de miles en 1.178, 1.150 y 1.152 de 1.179 filas (`23.410`) | Quitar el punto y pasar a entero | Validez | Corregir |
| R06 | poblacion.num_personas | Valor que no se convierte tras R05 (0 casos) | No convertible → cuarentena | Validez | Cuarentena |
| R07 | poblacion.distrito | Espacio inicial en las 1.179 filas | `trim` | Consistencia | Corregir |
| R08 | poblacion.cod_distrito | 1 cifra en 522 filas; el maestro usa 2 | Rellenar con ceros | Consistencia | Corregir |
| R09 | poblacion.fecha | Texto en español («1 de enero de 2026»), 9 valores de 2018 a 2026 | `date` con mapa de meses; no convertible → cuarentena | Validez | Corregir |
| R10 | poblacion.barrio | El código 101 aparece como «Los Jerónimos» en 1 fila (2025) y como «Los Cármenes» en 8 | Nombre por código: el más frecuente | Exactitud | Corregir |
| R11 | poblacion.cod_barrio + fecha | Clave: 131 × 9 = 1.179, 0 repetidas | Repetido → cuarentena | Unicidad | Cuarentena |
| R12 | poblacion.cod_distrito, cod_barrio | Deben existir en los maestros (0 sin cruce) | Anti-join; sin cruce → cuarentena | Integridad referencial | Cuarentena |
| R13 | poblacion.num_personas | Total = hombres + mujeres (0 descuadres) | Descuadre → cuarentena; restricción `suma_sexos` | Consistencia | Cuarentena |
 
#### `bronze_licencias_vut` (1.031 filas) → `silver_licencias_vut`
 
| ID | Tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R14 | licencias.COD_NDP | No es clave: 869 distintos en 1.031 filas; 109 repetidos (271 filas, licencias distintas del mismo edificio) | No se deduplica; indicador `ndp_repetido` | Unicidad | Marcar |
| R15 | licencias.EXPEDIENTE_LU | Clave real (1.031 distintos); 4 con espacio inicial | `trim` y clave de negocio; repetido → cuarentena | Unicidad | Corregir |
| R16 | licencias.DISTRITO | 70 grafías para 21 distritos | `nombre_norm`: 70 → 21 | Consistencia | Corregir |
| R17 | licencias.DISTRITO | Debe cruzar con el maestro (0 sin cruce) | Anti-join; sin cruce → cuarentena | Integridad referencial | Cuarentena |
| R18 | licencias.PLANTA | 44 variantes (`BAJA` 756, `Baja` 115…) | Mayúsculas, `trim` y espacios simples: 44 → 32 | Consistencia | Corregir |
| R19 | licencias.DIRECCION | Espacios sobrantes en 253 filas | `trim` y espacios simples | Consistencia | Corregir |
| R20 | licencias.EXPEDIENTE_LF, DECRETO_LF, RESOLUCION_LF | 154 licencias (14,94 %) sin ninguna columna LF | Indicador `sin_segunda_resolucion` | Completitud | Marcar |
| R21 | licencias.RESOLUCION_LU, DECRETO_LF | Fechas con hora (1.031 y 877 filas) | Pasar a `date` | Validez | Corregir |
| R22 | licencias.UNIDADES_VUT | Número como texto (de 1 a 48) | Entero; no numérico o < 1 → cuarentena | Validez | Cuarentena |
| R29 | licencias.DECRETO_LF, RESOLUCION_LF | Nombres cruzados: en LU la fecha está en `RESOLUCION_LU`; en LF, en `DECRETO_LF` (877) | Intercambiar los nombres de las columnas LF | Consistencia | Corregir |
 
#### `bronze_calendario_laboral` (3 ficheros `.ics`, 682 líneas) → `silver_festivos`
 
| ID | Tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R23 | calendario.value | Una línea del `.ics` por fila: fecha y nombre en filas distintas (42 eventos) | Un registro por evento; incompleto → cuarentena | Validez | Corregir |
| R24 | calendario.DTSTART | 2 formatos: `DTSTART:AAAAMMDDTHHMMSS` (28) y `DTSTART;VALUE=DATE:AAAAMMDD` (14) | 8 dígitos → `date`; no válida → cuarentena | Validez | Corregir |
| R25 | calendario.SUMMARY | Nombre de festivo vacío (0 casos) | `trim`; vacío → cuarentena | Completitud | Cuarentena |
| R26 | calendario (fecha) | Fecha repetida (0 casos: 42 fechas distintas) | Repetida → cuarentena | Unicidad | Cuarentena |
| R27 | calendario (año) | Se esperan 14 festivos por año (2024, 2025 y 2026) | `assert`: si un año no tiene 14, el notebook falla | Completitud | Control |
| R28 | calendario.SUMMARY | El 3 de abril de 2026 viene como «Jueves Santo» (repite el del 2 de abril) | Corregir a «Viernes Santo» | Exactitud | Corregir |
 
---
 
### Airbnb e INE (R30–R55)
 
#### `bronze_airbnb_listings` (93.435 filas, 4 fotos) → `silver_listings`
 
| ID | Tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R30 | listings.id + _snapshot_date | Clave: filas = ids distintos en las 4 fotos | Repetido → cuarentena; no se deduplica entre fotos | Unicidad | Cuarentena |
| R31 | listings.id, host_id, host_profile_id, listings_id | Valores de hasta 1,77·10¹⁸, más que la precisión de un double | Pasar a `bigint` | Validez | Corregir |
| R32 | listings.bathrooms | Vacío en el 48 % (100 % en septiembre); el número de `bathrooms_text` coincide en 48.834 de 48.841 | `banos` = número publicado o, si falta, el del texto; `banos_origen` (+44.499 filas) | Completitud | Corregir |
| R33 | listings.host_since | Solo se publica en diciembre; único por anfitrión (0 conflictos) | Completar por `host_id` desde diciembre (91,8 %); `host_since_origen` | Completitud | Corregir |
| R34 | listings.price | Texto `$1,234.00`: 0 % numérico | Quitar `$` y `,` → `precio` double (euros) | Validez | Corregir |
| R35 | listings.price | 114 filas > 1.000 €/plaza (bloqueo de 15.000 € de un anfitrión) | `precio_atipico`; la fila se conserva | Validez | Marcar |
| R36 | listings.license | Parte nacional y regional en un texto; `VT` escrito de 5 formas | `codigo_nacional`, `uso_nacional` (`NT`/`TU`) y `codigo_regional` como `VT-NNNN` | Consistencia | Corregir |
| R37 | listings.license | 761 códigos nacionales de relleno (`ESABCD…`, todo ceros) y 299 regionales todo ceros | No cuentan como registro | Validez | Marcar |
| R38 | listings.license | Texto libre: vacía en 43.871 filas (47,0 %), exenciones 20.662, «en proceso» 318 | `licencia_categoria` (6 valores); la fila se conserva | Validez | Corregir |
| R39 | listings.license | 160 filas citan 24 expedientes municipales; 8 existen en el registro (41 filas) | Esas filas pasan a `registrada` | Exactitud | Corregir |
| R40 | listings.latitude, longitude | Deben estar en Madrid (0 fuera) | Restricción `CHECK`; fuera → cuarentena | Validez | Cuarentena |
| R41 | listings.neighbourhood_group_cleansed | 21 de 21 distritos casan con el maestro | `cod_distrito` y `cudis` desde `silver_distritos` | Integridad referencial | Enriquecer |
| R42 | listings.neighbourhood_cleansed | 119 de 128 barrios casan; 8 con nombre anterior a 2017; Ambroz (56 filas) sin equivalencia | Tabla de equivalencias y `cod_barrio`; Ambroz solo con distrito | Integridad referencial | Corregir |
| R43 | listings (5 columnas `t`/`f`) | Booleanos como texto | Pasar a boolean | Validez | Corregir |
| R44 | listings.host_response_rate, host_acceptance_rate | `NN%` y `N/A`: 0 % numérico | Double sin `%`; `N/A` → nulo (también en `host_response_time`) | Validez | Corregir |
| R45 | listings.amenities, host_verifications | JSON válido (100 %) y lista de Python como texto | Pasar a `array<string>` | Consistencia | Corregir |
| R46 | listings.maximum_nights, calendar.maximum_nights | Valores por encima de 1.125, el máximo de Airbnb: 11.111 en 4 filas y 1.489 en 1 (listings), 11.111 en 365 (calendar) | Pasa a nulo | Validez | Corregir |
| R47 | listings (7 columnas de fecha) | Fechas como texto, 100 % ISO | Pasar a `date` | Validez | Corregir |
| R50 | listings.has_availability, availability_* | `availability_365` = calendario en el 87,2 %; 2.961 de las 2.965 diferencias tienen `has_availability = f` | `anuncio_activo`; `disponibilidad_fiable = false` en los inactivos | Exactitud | Marcar |
 
#### `bronze_airbnb_calendar` (8.438.629 filas, foto de septiembre) → `silver_calendario`
 
| ID | Tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R48 | calendar.listing_id + date | Clave: 365–367 días por anuncio, 0 repetidos | Repetido → cuarentena | Unicidad | Cuarentena |
| R49 | calendar.date, available, minimum_nights, maximum_nights | Fechas, `t`/`f` y números como texto | `date`, boolean e int | Validez | Corregir |
 
#### `bronze_ine_alquiler_distrito` (8.160 filas) y `bronze_ine_vt_municipio` (98.436 filas) → `silver_ine_alquiler` y `silver_ine_vt_municipio`
 
| ID | Tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R51 | ine_alquiler.Nombre, ine_vt_municipio.Nombre | Nombre con espacios sobrantes (también dobles o un tabulador antes del punto, en «Zarza-Perrunal, La») y medida en distinta posición | Espacios colapsados y trim; se separa en territorio y medida por los puntos | Consistencia | Corregir |
| R52 | ine_alquiler.Fecha/Anyo, ine_vt_municipio.Anyo/FK_Periodo | `Fecha` en milisegundos UTC da el año anterior (8.160 de 8.160); periodo en dos columnas | `anyo` y `periodo` (`AAAAMmm`); clave (`COD`, periodo); repetido → cuarentena | Validez | Corregir |
| R53 | ine_alquiler.Nombre (Madrid) | 21 distritos × 2 medidas como «Madrid distrito NN» | `cod_distrito` por número de distrito | Integridad referencial | Enriquecer |
| R54 | ine_vt_municipio.COD | 60 territorios con nombre repetido; el municipio de Madrid = suma de los distritos de la tabla 5 | Madrid por `COD`: `VTE4059`, `VTE15969` y `VTE15968` | Exactitud | Corregir |
 
#### `bronze_ine_vt_distrito` (20.920) y `bronze_ine_vt_seccion` (72.954) → `silver_ine_vt_distrito` y `silver_ine_vt_seccion`
 
| ID | Tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R55 | ine_vt_distrito, ine_vt_seccion (nota3, nota4, códigos) | Notas en texto: `nota3` en los 6.577 sin viviendas y `nota4` en 322 con secreto estadístico; columnas vacías o constantes | Notas → booleanos; códigos como texto; `cod_distrito` para Madrid | Consistencia | Corregir |
 
---
 
## Motivos de cuarentena
 
| Tabla de cuarentena | Reglas |
|---|---|
| `silver_distritos_cuarentena` | `R04_distrito_duplicado` |
| `silver_barrios_cuarentena` | `R12_distrito_inexistente` |
| `silver_poblacion_cuarentena` | `R06_num_personas_no_numerico`, `R09_fecha_invalida`, `R11_barrio_fecha_duplicado`, `R12_barrio_inexistente`, `R13_suma_sexos_distinta` |
| `silver_licencias_vut_cuarentena` | `R15_expediente_duplicado`, `R17_distrito_sin_cruce`, `R22_unidades_invalidas` |
| `silver_festivos_cuarentena` | `R23_evento_incompleto`, `R24_fecha_invalida`, `R25_nombre_vacio`, `R26_fecha_duplicada` |
| `silver_listings_cuarentena` | `R30_anuncio_foto_duplicado`, `R40_coordenada_fuera_madrid` |
| `silver_calendario_cuarentena` | `R48_dia_duplicado` |
| `silver_ine_alquiler_cuarentena`, `silver_ine_vt_municipio_cuarentena` | `R52_serie_periodo_duplicada` |
 
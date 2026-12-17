# Anexo · Informe de calidad

Recoge lo que pide el apartado 5 del enunciado: perfilado inicial y problemas detectados, catálogo de reglas, métricas antes y después (tabla y gráfico) y resumen de la cuarentena. Todo sale de los notebooks del repositorio: perfilado en `02a` y `02b`, limpieza en `03a` y `03b`, métricas en `04_metricas_calidad` (la metodología se explica en la sección 3) y reproceso de la cuarentena en `05_reproceso_cuarentena`.

---

## 1. Perfilado inicial y problemas detectados

### 1.1 Tablas bronze perfiladas

| Fuente | Tabla bronze | Filas | Columnas | Reglas |
|---|---|---|---|---|
| Ayuntamiento de Madrid | `bronze_distritos` | 21 | 6 | R01–R04 |
| Ayuntamiento de Madrid | `bronze_poblacion` | 1.179 | 10 | R05–R13 |
| Ayuntamiento de Madrid | `bronze_licencias_vut` | 1.031 | 12 | R14–R22, R29 |
| Ayuntamiento de Madrid | `bronze_calendario_laboral` | 872 líneas (56 eventos) | 1 | R23–R28 |
| Inside Airbnb | `bronze_airbnb_listings` | 93.435 (4 fotos) | 90 | R30–R47, R50 |
| Inside Airbnb | `bronze_airbnb_calendar` | 8.438.629 | 5 | R31, R46, R48, R49 |
| INE | `bronze_ine_alquiler_distrito` | 8.160 | 11 | R51–R53 |
| INE | `bronze_ine_vt_municipio` | 98.436 | 11 | R51, R52, R54 |
| INE | `bronze_ine_vt_distrito` | 20.920 | 19 | R55 |
| INE | `bronze_ine_vt_seccion` | 72.954 | 19 | R55 |

De cada tabla se obtuvo: filas y columnas, tipos, % de nulos y vacíos, valores distintos, mínimo y máximo, valores más frecuentes y patrones de formato.

### 1.2 Problemas detectados por dimensión

| Dimensión | Ayuntamiento | Airbnb | INE | Total | Problemas principales |
|---|---|---|---|---|---|
| Validez | 8 | 11 | 1 | **20** | Números y fechas que no se leen con su tipo: punto de miles, coma decimal, `$1,234.00`, `95%`, fechas en español, con hora o en formato `.ics`; valores de relleno (11.111 noches) |
| Consistencia | 9 | 2 | 2 | **13** | El mismo dato escrito de varias formas: 70 grafías de distrito, 44 de planta, códigos de 1 y 2 cifras, espacios sobrantes, columnas LF con los nombres cruzados |
| Unicidad | 5 | 2 | 0 | **7** | Claves comprobadas en todas las tablas (0 duplicados); `COD_NDP` no es clave |
| Completitud | 3 | 2 | 0 | **5** | Columnas que Airbnb solo publica en algunas fotos (`host_since`, `bathrooms`); 154 licencias sin segunda resolución |
| Integridad referencial | 2 | 2 | 1 | **5** | Códigos sin el cero y nombres que no cruzan con los maestros; INE sin código de distrito; 9 barrios de Airbnb con nombre antiguo |
| Exactitud | 2 | 2 | 1 | **5** | Barrio 101 con dos nombres, Viernes Santo de 2026 mal nombrado, municipio y provincia de Madrid con el mismo nombre |
| **Total** | **29** | **21** | **5** | **55** | |

---

## 2. Catálogo de reglas

- **Acciones:** *Corregir* (se arregla con seguridad) · *Marcar* (se conserva y se añade un indicador) · *Cuarentena* (se aparta a `silver_<entidad>_cuarentena` con `motivo` y fecha de ingesta) · *Enriquecer* (se añade una clave o un dato de otra fuente) · *Control* (`assert` que detiene el notebook si no se cumple).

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

#### `bronze_calendario_laboral` (4 ficheros `.ics`, 872 líneas) → `silver_festivos`

| ID | Tabla.columna | Problema detectado | Regla aplicada | Dimensión | Acción |
|---|---|---|---|---|---|
| R23 | calendario.value | Una línea del `.ics` por fila: fecha y nombre en filas distintas (56 eventos) | Un registro por evento; incompleto → cuarentena | Validez | Corregir |
| R24 | calendario.DTSTART | 2 formatos: `DTSTART:AAAAMMDDTHHMMSS` (28 en 2024 y 205) y `DTSTART;VALUE=DATE:AAAAMMDD` (28 en 2026 y 2027) | 8 dígitos → `date`; no válida → cuarentena | Validez | Corregir |
| R25 | calendario.SUMMARY | Nombre de festivo vacío (0 casos) | `trim`; vacío → cuarentena | Completitud | Cuarentena |
| R26 | calendario (fecha) | Fecha repetida (0 casos: 56 fechas distintas) | Repetida → cuarentena | Unicidad | Cuarentena |
| R27 | calendario (año) | Se esperan 14 festivos por año (2024, 2025, 2026 y 2027) | `assert`: si un año no tiene 14, el notebook falla | Completitud | Control |
| R28 | calendario.SUMMARY | El 3 de abril de 2026 viene como «Jueves Santo» (repite el del 2 de abril) | Corregir a «Viernes Santo» | Exactitud | Corregir |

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

## 3. Métricas antes y después

### 3.1 Cómo se mide

- **Dimensiones:** las seis de clase (completitud, validez, consistencia, unicidad, exactitud y actualidad). La integridad referencial se mide como métrica de consistencia («¿coincide entre sistemas?»).
- **Antes y después con la misma función:** cada medida se calcula sobre bronze, con el valor tal cual llegó, y sobre silver. La diferencia es el efecto de la limpieza.

| Dimensión | Qué detalla |
|---|---|
| **Completitud** | Las filas conservadas (las 10 tablas) y las columnas obligatorias de cada tabla, con en qué columnas **no** se mide y por qué |
| **Validez** | Cada columna con el tipo y el rango que se le exige |
| **Consistencia** | Dos tablas: la **forma correcta** de cada columna y la **integridad referencial**, con cada columna y el maestro contra el que se cruza |
| **Unicidad** | La clave de cada tabla |
| **Exactitud** | Las 4 comparaciones con referencia externa |
| **Actualidad** | La columna de fecha que se usa en cada tabla |

- **Un defecto cuenta una sola vez:** validez, consistencia e integridad se miden sobre los valores informados; un vacío es incompleto, no inválido.
- **Resumen:** cada dimensión de una tabla es el % de comprobaciones superadas (Σ ok / Σ n); el índice de una tabla es la media de sus dimensiones (cada una pesa igual); cada dimensión del proyecto es la media de las tablas que la miden, y el índice del proyecto, la media de esas dimensiones.
- **Control:** el notebook se para si alguna métrica empeora.

Resultados de la tabla Delta `calidad_metricas` (una fila por tabla, columna y métrica, con `n`, `ok` y % antes y después, y `fecha_calculo`).

### 3.2 Resultados por tabla y dimensión (antes → después, %)

| Tabla silver | Completitud | Validez | Consistencia | Unicidad | Exactitud | **Índice** |
|---|---|---|---|---|---|---|
| `silver_distritos` | 100 → 100 | 0 → 100 | 100 → 100 | 100 → 100 | — | **75 → 100** |
| `silver_poblacion` | 100 → 100 | 1,21 → 100 | 51,91 → 100 | 100 → 100 | 99,92 → 100 | **70,61 → 100** |
| `silver_licencias_vut` | 100 → 100 | 35,08 → 100 | 65,25 → 100 | 100 → 100 | — | **75,08 → 100** |
| `silver_festivos` | 100 → 100 | 0 → 100 | 0 → 100 | 100 → 100 | 75 → 100 | **55 → 100** |
| `silver_listings` | 88,46 → 98,27 | 96,33 → 100 | 96,21 → 99,97 | 100 → 100 | — | **95,25 → 99,56** |
| `silver_calendario` | 100 → 100 | 100 → 100 | 100 → 100 | 100 → 100 | — | **100 → 100** |
| `silver_ine_alquiler` | 100 → 100 | 100 → 100 | 0 → 100 | 100 → 100 | — | **75 → 100** |
| `silver_ine_vt_municipio` | 100 → 100 | 100 → 100 | 0 → 100 | 100 → 100 | 50 → 100 | **70 → 100** |
| `silver_ine_vt_distrito` | 100 → 100 | 100 → 100 | 99,8 → 100 | 100 → 100 | 100 → 100 | **99,96 → 100** |
| `silver_ine_vt_seccion` | 100 → 100 | 100 → 100 | 93,71 → 100 | 100 → 100 | — | **98,43 → 100** |

«—»: la dimensión no se mide en esa tabla porque no hay referencia externa con la que comparar.

### 3.3 Resultado del proyecto

| Dimensión | Antes | Después |
|---|---|---|
| Completitud | 98,85 | 99,83 |
| Validez | 63,26 | 100 |
| Consistencia | 60,69 | 100 |
| Unicidad | 100 | 100 |
| Exactitud | 81,23 | 100 |
| **Índice del proyecto** | **80,81** | **99,97** |

![Índice de calidad antes y después por tabla y del proyecto](docs/indice_calidad.png)

### 3.4 Lectura de los resultados

- **El problema de las fuentes eran los formatos, no los huecos ni los duplicados.** Completitud (98,9 %) y unicidad (100 %) ya eran altas en origen. Las dimensiones bajas eran **validez (63,3 %)**, valores que no se leían con su tipo, y **consistencia (60,7 %)**, el mismo dato escrito de varias formas o sin clave para cruzar. La limpieza lleva las dos al 100 %.

**Actualidad** (antes = después: la limpieza no hace más reciente un dato)

| Fuente | Dato más reciente |
|---|---|
| Inside Airbnb (listings y calendario) | Foto del 17 de septiembre de 2026 |
| Padrón (población) | 1 de enero de 2026 |
| INE · viviendas turísticas | Periodo 2026M05 (semestral) |
| INE · índice de alquiler | Año 2024 |

---

## 4. Resumen de la cuarentena

| Tabla de cuarentena | Motivos posibles | Filas |
|---|---|---|
| `silver_distritos_cuarentena` | `R04_distrito_duplicado` | 0 |
| `silver_barrios_cuarentena` | `R12_distrito_inexistente` | 0 |
| `silver_poblacion_cuarentena` | `R06_num_personas_no_numerico`, `R09_fecha_invalida`, `R11_barrio_fecha_duplicado`, `R12_barrio_inexistente`, `R13_suma_sexos_distinta` | 0 |
| `silver_licencias_vut_cuarentena` | `R15_expediente_duplicado`, `R17_distrito_sin_cruce`, `R22_unidades_invalidas` | 0 |
| `silver_festivos_cuarentena` | `R23_evento_incompleto`, `R24_fecha_invalida`, `R25_nombre_vacio`, `R26_fecha_duplicada` | 0 |
| `silver_listings_cuarentena` | `R30_anuncio_foto_duplicado`, `R40_coordenada_fuera_madrid` | 0 |
| `silver_calendario_cuarentena` | `R48_dia_duplicado` | 0 |
| `silver_ine_alquiler_cuarentena` | `R52_serie_periodo_duplicada` | 0 |
| `silver_ine_vt_municipio_cuarentena` | `R52_serie_periodo_duplicada` | 0 |

`silver_ine_vt_distrito` y `silver_ine_vt_seccion` no tienen cuarentena.

**Por qué está vacía.** Con los datos reales, todo lo que se encontró se pudo **corregir o marcar** sin perder información: los valores de relleno pasan a nulo (R46), Ambroz conserva su distrito (R42) y los precios atípicos se marcan (R35). La cuarentena queda para lo que no se puede corregir con seguridad. Su funcionamiento se comprueba en cada tabla con `assert` silver + cuarentena = bronze, y la métrica **% filas conservadas** es 100 % en las 10 tablas.

### Demostración del mecanismo (`05_reproceso_cuarentena`)

Como con los datos reales no hay filas en cuarentena, el ciclo completo se demuestra sobre **copias** de `silver_poblacion` y `silver_listings` (`DEEP CLONE`). Se inyecta una fila defectuosa por motivo y se comprueba que cae en su cuarentena con su motivo exacto (mismas condiciones que `03a` y `03b`). Después, las corregibles se reintegran con `MERGE` y el duplicado se descarta. Resultado (tabla `cuarentena_reproceso_log`):

| Motivo | Tabla de cuarentena | Filas reales | Inyectadas | Acción | Resueltas | Pendientes |
|---|---|---|---|---|---|---|
| `R06_num_personas_no_numerico` | `silver_poblacion_cuarentena` | 0 | 1 | reintegrada | 1 | 0 |
| `R13_suma_sexos_distinta` | `silver_poblacion_cuarentena` | 0 | 1 | reintegrada | 1 | 0 |
| `R30_anuncio_foto_duplicado` | `silver_listings_cuarentena` | 0 | 1 | descartada | 1 | 0 |
| `R40_coordenada_fuera_madrid` | `silver_listings_cuarentena` | 0 | 1 | reintegrada | 1 | 0 |

- **Antes y después del reproceso** se cumple silver + cuarentena = bronze + filas inyectadas.
- **R30** no crea un anuncio nuevo: el duplicado actualiza el existente (su precio), como corresponde a una clave repetida.
- **Idempotencia:** repetir los `MERGE` no cambia el número de filas.
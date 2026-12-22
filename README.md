# Pisos turísticos y alquiler residencial en Madrid · Pipeline ETL

Trabajos 1 (ingesta y calidad) y 2 (modelo dimensional y orquestación) de *Extracción, Transformación y Carga* (CUNEF Universidad, curso 2026-27).

Pipeline en **Databricks Free Edition** (Delta Lake y Unity Catalog, esquema `workspace.vut_madrid`) con arquitectura *medallion*, orquestado con un Job:

- **Bronze:** copia fiel de cada fuente, todo como texto, con linaje (`_source_file`, `_ingest_ts`).
- **Silver:** datos limpios y validados según un catálogo de reglas (R01–R55). Lo que no se puede corregir con seguridad no se borra, sino que va a una tabla de **cuarentena** (`silver_<tabla>_cuarentena`) con el motivo (el ID de la regla).
- **Gold:** modelo dimensional de Kimball, una constelación de **6 hechos** con dimensiones conformadas y una dimensión **SCD2** de anuncios, que se carga de forma incremental e idempotente, lote a lote (cada lote es una foto trimestral de Inside Airbnb).
- **Consumo:** 5 preguntas de negocio en SQL, vistas y un *dashboard* de Databricks SQL.
- **Calidad:** métricas antes y después de la limpieza (T1) y 51 controles de gold que detienen el Job si algo no cuadra (T2).

**Autores:** José Juan Torres Alcántara y David Martín Montalbán.

**Repositorio:** https://github.com/DavidMartinMontalban/Proyecto-ETL · **Versiones entregadas:** tags [`entrega-t1`](https://github.com/DavidMartinMontalban/Proyecto-ETL/releases/tag/entrega-t1) (Trabajo 1) y [`entrega-t2`](https://github.com/DavidMartinMontalban/Proyecto-ETL/releases/tag/entrega-t2) (Trabajo 2)

## Fuentes de datos y licencias

| Fuente | Conjunto de datos | Enlace | Licencia |
|---|---|---|---|
| Ayuntamiento de Madrid | Distritos municipales | [Descarga XLSX](https://datos.madrid.es/dataset/300497-0-distritos-municipales-madrid/resource/300497-1-distritos-municipales-madrid/download/300497-1-distritos-municipales-madrid.xlsx) | Condiciones de reutilización del Portal de Datos Abiertos del Ayuntamiento de Madrid |
| Ayuntamiento de Madrid | Población por distrito y barrio | [CSV](https://datos.madrid.es/egob/catalogo/300557-0-poblacion-distrito-barrio.csv) | Ídem |
| Ayuntamiento de Madrid | Viviendas de uso turístico con licencia | [XLSX (Geoportal)](https://geoportal.madrid.es/fsdescargas/IDEAM_WBGEOPORTAL/VIVIENDA/VIVIENDAS_TURISTICAS/VIVIENDAS_USO_TURISTICO.xlsx) | Ídem |
| Ayuntamiento de Madrid | Calendario laboral (festivos) | [Ficha del conjunto](https://datos.madrid.es/dataset/300082-0-calendario_laboral/resource) | Ídem |
| Inside Airbnb | Anuncios y calendario de Madrid (4 fotos) | [insideairbnb.com](https://data.insideairbnb.com/spain/comunidad-de-madrid/madrid) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| INE | Índice de precios de vivienda en alquiler por distritos (tabla 59061) | [API](https://servicios.ine.es/wstempus/js/ES/DATOS_TABLA/59061) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| INE | Viviendas turísticas: por municipio (API, tabla 39363) y por distrito y sección censal (Excel de la tabla 5 de la estadística experimental) | [API](https://servicios.ine.es/wstempus/js/ES/DATOS_TABLA/39363) · [Estadística experimental](https://www.ine.es/experimental/viv_turistica) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |

Condiciones de uso:

- **Ayuntamiento de Madrid:** los datos se pueden reutilizar citando la fuente. No se puede sugerir que el Ayuntamiento participa, patrocina o apoya la reutilización, y hay que conservar los metadatos de fecha de actualización y condiciones de reutilización. Las condiciones exactas son las de cada conjunto de datos en [datos.madrid.es](https://datos.madrid.es).
- **Inside Airbnb:** CC BY 4.0, con atribución a Inside Airbnb. Más información en su [política de datos](https://insideairbnb.com/data-policies/).
- **INE:** la licencia general de la información estadística de su web es CC BY 4.0 (ver su [aviso legal](https://www.ine.es/dyngs/AYU/index.htm?cid=125)). Se cita como «Elaboración propia con datos extraídos del sitio web del INE: www.ine.es».

Los ficheros originales no se incluyen en el repositorio: se descargan al volumen `raw` de Databricks al ejecutar los notebooks.

## Estructura del repositorio

| Ruta | Contenido |
|---|---|
| `notebooks/` | Los notebooks del pipeline, del `00` al `11` (ver «Orden de ejecución») |
| `databricks.yml` | Bundle que despliega el Job en dos entornos, `dev` y `prod`, cambiando solo el catálogo y el esquema |
| `jobs/vut_madrid_pipeline.yml` | Definición del Job que ejecuta el pipeline completo (15 tareas), exportada de Databricks |
| `pipelines/` | Pipeline declarativo (Lakeflow) con licencias y SCD2 de anuncios, y su definición (`vut_madrid_declarativo.yml`) |
| `sql/preguntas_negocio.sql` | Las consultas de las 5 preguntas de negocio, para ejecutarlas en el SQL editor |
| `dashboards/vut_madrid_contexto.lvdash.json` | Definición del *dashboard* de Databricks SQL |
| `scripts/descarga_local.py` | Descarga en el ordenador los dos Excel del INE que Databricks Free Edition no puede bajar (solo usa la librería estándar de Python) |
| `docs/informe_calidad.md` | Informe de calidad del T1 (anexo de la memoria): perfilado, catálogo de reglas R01–R55, metodología, métricas antes y después, y cuarentena |
| `docs/indice_calidad.png` | Gráfico del índice de calidad antes y después |
| `docs/evidencias/` | Evidencias del T2: resultados de las consultas en el SQL editor (CSV), capturas del Job, del pipeline declarativo y del *dashboard* |
| `docs/memoria/` | Memorias de los trabajos |

## Cómo ejecutarlo

**Requisitos:** - Este repositorio añadido como carpeta Git: *Workspace → Create → Git folder* → URL `https://github.com/DavidMartinMontalban/Proyecto-ETL` (es público, no pide credenciales). Para una versión entregada, cambia al tag `entrega-t1` (Trabajo 1) o `entrega-t2` (Trabajo 2).

**Antes de empezar (una sola vez):** el INE no permite la descarga desde Databricks Free Edition (error de certificado SSL). Hay que bajar los dos Excel en el ordenador y subirlos a mano:

1. Ejecuta `python scripts/descarga_local.py`. Deja en la carpeta actual `exp_viv_turistica_tabla5_NOV2025.xlsx` y `exp_viv_turistica_tabla5_MAY2026.xlsx`.
2. Ejecuta `00_config` (crea el esquema y los volúmenes).
3. En Databricks, ve a *Catalog → workspace → vut_madrid → raw → ine_viviendas_turisticas* y pulsa *Upload to this volume* para subir los dos ficheros con esos mismos nombres.

### Opción A · Con el Job (recomendada)

El Job `vut_madrid_pipeline` ejecuta el pipeline completo, de bronze a las consultas, en 15 tareas con dependencias. Lee los notebooks directamente de la rama `main` de este repositorio, que es público, así que no necesita credenciales.

1. *Jobs & Pipelines → Create → Job* → menú **⋮ → Edit as YAML** → pega el contenido de `jobs/vut_madrid_pipeline.yml` → guarda. Antes de guardar, cambia el correo de `on_failure` y las rutas de `parent_path` por las de tu usuario, y en `parameters` sustituye `${var.catalog}` por `workspace` y `${var.schema}` por `vut_madrid`, porque esas variables solo se resuelven al desplegar con el bundle.
2. **Run now**. Con los parámetros por defecto (`modo = full`) reconstruye todo desde cero en unos 20 minutos.
3. **Run now with different parameters** con `modo = incremental` y `fecha_foto = 2026-09-17` aplica solo ese lote. Como ya está cargado, no cambia nada (idempotencia).
4. El resultado de cada ejecución está en la salida de la última tarea, `auditoria` (`"estado_global": "OK"`), y en la tabla `pipeline_ejecuciones`.

| Parámetro del Job | Valor por defecto | Para qué sirve |
|---|---|---|
| `catalog`, `schema` | `workspace`, `vut_madrid` | Catálogo y esquema de Unity Catalog |
| `modo` | `full` | `full` reconstruye las tablas de anuncios con los 4 lotes, e `incremental` aplica solo el lote `fecha_foto` |
| `fecha_foto` | `2026-09-17` | Foto de Inside Airbnb que se aplica en modo `incremental` |

Las tareas reintentan una vez, al cabo de un minuto, si fallan. El Job no admite dos ejecuciones a la vez, para que dos `MERGE` no escriban en las mismas tablas. Tiene una programación trimestral **en pausa** (el día 25 de marzo, junio, septiembre y diciembre, después de cada foto de Inside Airbnb) y avisa por correo si falla.

**Despliegue en varios entornos.** El fichero `databricks.yml` convierte el repositorio en un bundle con dos entornos: `dev`, que escribe en `workspace.vut_madrid`, y `prod`, que escribe en `workspace.vut_madrid_prod`. El Job es el mismo y solo cambian los valores de `catalog` y `schema`. Se despliega con `databricks bundle deploy -t dev` o `-t prod`.

### Opción B · Notebook a notebook
**Orden de ejecución.** Se ejecuta todo en orden numérico y, dentro de cada número, **primero la `a` y luego la `b`**. Los notebooks 02a, 02b y 06 son de análisis y no forman parte del Job:

| Orden | Notebook | Qué hace | Resultado principal |
|---|---|---|---|
| 1 | `00_config` | Crea el esquema, los volúmenes y las carpetas de origen | `workspace.vut_madrid`, volúmenes `raw` y `ops` |
| 2 | `01a_bronze_ayuntamiento` | Ingesta de las fuentes del Ayuntamiento | `bronze_distritos`, `bronze_poblacion`, `bronze_licencias_vut`, `bronze_calendario_laboral` |
| 3 | `01b_bronze_airbnb_ine` | Ingesta de Inside Airbnb e INE (la más lenta: el calendario tiene unos 8,4 millones de filas) | `bronze_airbnb_listings`, `bronze_airbnb_calendar`, `bronze_ine_alquiler_distrito`, `bronze_ine_vt_municipio`, `bronze_ine_vt_distrito`, `bronze_ine_vt_seccion` |
| 4 | `02a_perfilado_ayuntamiento` | Perfilado de las fuentes del Ayuntamiento | Problemas de calidad detectados |
| 5 | `02b_perfilado_airbnb_ine` | Perfilado de Airbnb e INE | Problemas de calidad detectados |
| 6 | `03a_silver_ayuntamiento` | Limpieza y reglas del Ayuntamiento | `silver_*` y `silver_*_cuarentena` |
| 7 | `03b_silver_airbnb_ine` | Limpieza y reglas de Airbnb e INE | `silver_*` y `silver_*_cuarentena` |
| 8 | `04_metricas_calidad` | Calidad antes (bronze) y después (silver) | `calidad_metricas` |
| 9 | `05_reproceso_cuarentena` | Demuestra el ciclo de la cuarentena sobre copias (`DEEP CLONE`) | `cuarentena_reproceso_log` |
| 10 | `06_diseño_modelo` | Análisis de los cambios entre fotos y validaciones que justifican el diseño | Cifras del diseño |
| 11 | `07a_gold_dim_comunes` | Dimensiones conformadas | `dim_fecha`, `dim_distrito`, `dim_geografia`, `dim_seccion_censal` |
| 12 | `07b_gold_dim_anuncio` | Dimensiones de anuncios, SCD1 y SCD2 por lote | `dim_anfitrion`, `dim_anuncio` |
| 13 | `08a_gold_hechos_contexto` | Hechos de contexto | `fact_licencia_vut`, `fact_vt_ine`, `fact_poblacion`, `fact_alquiler_distrito` |
| 14 | `08b_gold_hechos_anuncios` | Hechos de anuncios por lote (`fact_disponibilidad` tiene unos 8,4 millones de filas) | `fact_anuncio_foto`, `fact_disponibilidad` |
| 15 | `09_gold_calidad` | 51 controles de gold: filas, grano, miembro desconocido, huérfanos, SCD2 y sumas de control | `gold_calidad` |
| 16 | `10a_consultas_anuncios` | Preguntas P1, P2 y P5 | `vw_legalidad_distrito` |
| 17 | `10b_consultas_contexto` | Preguntas P3 y P4 | `vw_contexto_distrito`, `vw_densidad_vs_alquiler`, `vw_anuncios_vs_ine` |
| 18 | `11_auditoria` | Registra una ejecución del Job (a mano, la última terminada) | `pipeline_ejecuciones` |

Los notebooks de gold (`07b` y `08b`) tienen los *widgets* `modo` y `fecha_foto`. Al ejecutarlos a mano, con `modo = full`, cargan los 4 lotes.

### Ficheros que se descargan

Los notebooks `01a` y `01b` descargan los originales al volumen `raw` (`/Volumes/workspace/vut_madrid/raw/`). No hace falta subir nada salvo los dos Excel del paso 0. Si un fichero ya está en el volumen, no se vuelve a descargar (parámetro `REDESCARGAR`).

| Notebook | Fuente | Ruta en `raw/` | Formato |
|---|---|---|---|
| `01a` | Ayuntamiento · Distritos | `ayto_distritos/distritos.xlsx` | XLSX |
| `01a` | Ayuntamiento · Población por distrito y barrio | `ayto_poblacion/poblacion_distrito_barrio.csv` | CSV (`;`) |
| `01a` | Ayuntamiento · Viviendas de uso turístico | `ayto_licencias/viviendas_uso_turistico.xlsx` | XLSX |
| `01a` | Ayuntamiento · Calendario laboral 2024, 2025, 2026 y 2027 | `ayto_calendario/calendario_<año>.ics` | iCalendar |
| `01b` | Inside Airbnb · Anuncios (4 fotos) | `airbnb/<foto>/listings.csv.gz` | CSV comprimido |
| `01b` | Inside Airbnb · Calendario (última foto) | `airbnb/2026-09-17/calendar.csv.gz` | CSV comprimido |
| `01b` | INE · Alquiler por distritos (API, tabla 59061) | `ine_alquiler/ine_alquiler_59061.json` | JSON |
| `01b` | INE · Viviendas turísticas por municipio (API, tabla 39363) | `ine_viviendas_turisticas/ine_vt_39363.json` | JSON |
| paso 0 | INE · Viviendas turísticas por distrito y sección (tabla 5) | `ine_viviendas_turisticas/exp_viv_turistica_tabla5_<NOV2025\|MAY2026>.xlsx` | XLSX |

Inside Airbnb solo mantiene públicas las fotos recientes. Por si alguna deja de estar disponible, hay una copia de los 5 ficheros usados en la Release [`datos-airbnb`](../../releases/tag/datos-airbnb) de este repositorio (CC BY 4.0, sin modificar).

Cada respuesta correcta de las APIs del INE se copia también en `api_fallback/`. Si en una ejecución posterior la API falla, se usa esa copia, y la tabla `ingesta_log` lo registra en la columna `origen`.

### Cómo comprobar que todo ha ido bien

- **Cada notebook termina con comprobaciones (`assert`)**: si algo no cuadra, se para con un mensaje que dice qué falla.
- **`ingesta_log`** tiene una fila por tabla bronze cargada, con su origen y su número de filas.
- **`04_metricas_calidad`** muestra el índice de calidad del proyecto: 80,81 antes y 99,97 después. También comprueba que ninguna métrica empeora.
- **`05_reproceso_cuarentena`** termina con las copias borradas y las tablas reales intactas.
- **`09_gold_calidad`** ejecuta 51 controles sobre gold y los guarda en `gold_calidad`. Si alguno falla, el notebook termina con error y el Job se detiene antes de las consultas.
- **La idempotencia** se comprueba en `07a`, `07b`, `08a` y `08b`: al repetir el último lote, las métricas del `MERGE` en `DESCRIBE HISTORY` dan 0 filas insertadas y 0 actualizadas.
- **`pipeline_ejecuciones`** tiene una fila por tarea e intento de cada ejecución del Job, con su estado y su duración.

### Si algo falla

| Problema | Solución |
|---|---|
| `01b` no encuentra `exp_viv_turistica_tabla5_*.xlsx` | Falta el paso 0: sube los dos Excel a `raw/ine_viviendas_turisticas/` con esos nombres |
| Una descarga falla tras los 3 reintentos | El error dice la ruta exacta: descarga el fichero en el ordenador desde la URL de la tabla de fuentes, súbelo a esa ruta del volumen y vuelve a ejecutar el notebook |
| La API del INE no responde | Se usa la copia de `api_fallback/`. En la primera ejecución todavía no existe esa copia: espera unos minutos y vuelve a ejecutar |
| Un notebook da error por una tabla que no existe | No se ha ejecutado el anterior: sigue el orden de los pasos 1 a 18 |
| La descarga de una foto de Inside Airbnb da error 404 | La foto ya no está en la web de Inside Airbnb. Descárgala de la Release `datos-airbnb`, quítale la fecha del nombre (`listings.csv.gz` o `calendar.csv.gz`) y súbela a `raw/airbnb/<foto>/`, creando la carpeta con la fecha de la foto. Después vuelve a ejecutar `01b` |
| `09_gold_calidad` falla | Algún control de gold no cuadra: la tabla `gold_calidad` dice cuál, con su valor y el esperado |
| `07b` falla en modo `incremental` con «El lote … es anterior a la última versión cargada» | Se ha pedido un lote más antiguo que el último aplicado, lo que desordenaría la historia de la SCD2. Usa una `fecha_foto` igual o posterior, o ejecuta con `modo = full` |
| El Job falla en la primera tarea sin mensaje claro | Revisa que el cómputo *serverless* esté disponible: la edición gratuita tiene un límite de uso diario |
| El *dashboard* no muestra datos | Sus consultas leen `workspace.vut_madrid`: hay que haber ejecutado el Job (crea las vistas `vw_*`) o cambiar el esquema en los *datasets* |

Nota:

- Cada notebook se puede volver a ejecutar sin duplicar datos. Las tablas bronze y silver se sobrescriben, y las de gold se cargan con `MERGE` por la clave del grano.
- Las tablas de registro (`ingesta_log`, `calidad_metricas`, `cuarentena_reproceso_log`, `gold_calidad` y `pipeline_ejecuciones`) añaden filas en cada ejecución con su fecha, para conservar el histórico.

## Parámetros

Los parámetros del Job (`catalog`, `schema`, `modo` y `fecha_foto`) se explican en la opción A de «Cómo ejecutarlo». Los de la ingesta del T1 se cambian en la celda indicada, sin tocar el resto del código:

| Parámetro | Notebook | Valor actual | Para qué sirve |
|---|---|---|---|
| `CATALOG`, `SCHEMA` | todos | `workspace`, `vut_madrid` | Catálogo y esquema de Unity Catalog |
| `FOTOS_AIRBNB` | `01b` | `2025-12-14`, `2026-03-24`, `2026-06-20`, `2026-09-17` | Fotos de Inside Airbnb que se cargan; una foto nueva es una fecha más en la lista (carga incremental) |
| `FOTO_CALENDARIO` | `01b` | la última foto | Foto de la que se toma el calendario |
| `N_ULTIMOS` | `01b` | `10` | Últimos periodos pedidos a la API del INE (alquiler, tabla 59061) |
| `N_ULTIMOS_VT` | `01b` | `4` | Últimos periodos pedidos a la API del INE (viviendas turísticas, tabla 39363) |
| `PERIODOS_TABLA5` | `01b` | `NOV2025`, `MAY2026` | Ficheros de la tabla 5 del INE (distrito y sección) |
| `USAR_API` | `01b` | `True` | `False`: usa directamente la copia de respaldo de `raw/api_fallback/` |
| `REDESCARGAR` | `01a`, `01b` | `False` | `True`: vuelve a descargar aunque el fichero ya esté en el volumen |

## Modelo dimensional (Trabajo 2)

La capa gold es una **constelación** de 6 hechos que comparten dimensiones conformadas, diseñada según Kimball. Las cifras que justifican cada decisión están en `06_diseño_modelo`.

### Hechos

| Hecho | Tipo | Grano («una fila por…») | Filas |
|---|---|---|---|
| `fact_anuncio_foto` | Snapshot periódico (trimestral) | Anuncio y foto de Inside Airbnb | 93.435 |
| `fact_disponibilidad` | Snapshot diario | Anuncio y día del calendario publicado | 8.438.629 |
| `fact_licencia_vut` | Transacción | Licencia de vivienda de uso turístico | 1.031 |
| `fact_vt_ine` | Snapshot periódico (semestral) | Sección censal y periodo del INE | 4.900 |
| `fact_poblacion` | Snapshot periódico (anual) | Barrio y año | 1.179 |
| `fact_alquiler_distrito` | Snapshot periódico (anual) | Distrito y año | 210 |

### Dimensiones

| Dimensión | Tipo | Filas (con el miembro `-1`) |
|---|---|---|
| `dim_fecha` | Generada (2015-2027), con festivos y puentes | 4.749 |
| `dim_distrito` | SCD1, versión recortada de `dim_geografia` | 22 |
| `dim_geografia` | SCD1, barrio con su distrito y un barrio desconocido por distrito | 153 |
| `dim_seccion_censal` | SCD1 | 2.451 |
| `dim_anfitrion` | SCD1, con máscara de columna en el nombre (PII) | 11.869 |
| `dim_anuncio` | **SCD2** por foto trimestral | 39.371 |

### Matriz bus

| Hecho | `dim_fecha` | `dim_distrito` | `dim_geografia` | `dim_seccion_censal` | `dim_anuncio` | `dim_anfitrion` |
|---|---|---|---|---|---|---|
| `fact_anuncio_foto` | ✓ | | ✓ | | ✓ | ✓ |
| `fact_disponibilidad` | ✓ (2 roles) | | | | ✓ | |
| `fact_licencia_vut` | ✓ (2 roles) | ✓ | | | | |
| `fact_vt_ine` | ✓ | | | ✓ | | |
| `fact_poblacion` | ✓ | | ✓ | | | |
| `fact_alquiler_distrito` | ✓ | ✓ | | | | |

### Carga incremental e idempotente

- **Cada foto trimestral de Inside Airbnb es un lote:** 2025-12-14 es la carga inicial, y 2026-03-24, 2026-06-20 y 2026-09-17 son lotes de cambios reales.
- **`dim_anuncio` es SCD2** con un `MERGE` *staged union* por lote: el anfitrión, el tipo y la licencia generan versiones nuevas, con vigencia `[valido_desde, valido_hasta)`. Las 4 fotos dan 30.472 anuncios y 8.898 versiones nuevas.
- **Los hechos se cargan con `MERGE` por la clave del grano**, y cada fila apunta a la versión del anuncio vigente en su foto.
- **Claves subrogadas deterministas** con `xxhash64` de la clave de negocio, y miembro desconocido `-1` en todas las dimensiones.
- **Gobierno:** comentarios en todas las tablas y columnas, restricciones `CHECK`, etiquetas `capa`, `dominio` y `contiene_pii`, y *liquid clustering* por `sk_fecha` en `fact_disponibilidad`.

## Preguntas de negocio y consumo

Las consultas están en `10a_consultas_anuncios` y `10b_consultas_contexto`, con su interpretación, y las mismas consultas en `sql/preguntas_negocio.sql`, para el SQL editor. Sus resultados están en `docs/evidencias/` (un CSV por consulta).

| Pregunta | Resultado principal |
|---|---|
| **P1 · Concentración** | El 3,54 % de los anfitriones (308) reúne el 40,83 % de los anuncios, y los 10 mayores el 11,08 % |
| **P2 · Legalidad** | El 47,22 % de los anuncios no declara licencia, y hay 8,22 anuncios de vivienda completa y corta estancia por cada vivienda con licencia municipal (26,27 en Centro) |
| **P3 · Oferta anunciada frente a oficial** | 1,28 anuncios por vivienda turística del INE en junio de 2026 (1,12 en diciembre de 2025), y 3,10 viviendas turísticas por cada 1.000 habitantes (30,59 en Centro) |
| **P4 · Relación con el alquiler** | La subida del alquiler entre 2015 y 2024 va del 19,52 % al 24,30 % según el distrito, y no sigue de forma clara a la densidad turística (comparación descriptiva, no causal) |
| **P5 · Evolución** | Saldo de −1.507 anuncios entre diciembre y septiembre, y el 92,65 % de las versiones nuevas cambian la licencia. La SCD2 permite consultar cómo era un anuncio en cualquier fecha |

Las técnicas que usan son funciones de ventana (`RANK()`, `SUM() OVER`, `LAG` y `LEAD`), el cruce entre hechos por el distrito, que es un atributo conformado, y la búsqueda por vigencia en la SCD2.

**Dashboard.** `dashboards/vut_madrid_contexto.lvdash.json` es un *dashboard* de Databricks SQL con 5 gráficas y un filtro por distrito, construido sobre las vistas `vw_*` que crean `10a` y `10b`. Se abre directamente desde la carpeta Git, después de ejecutar el Job.

## Pipeline declarativo

`pipelines/vut_madrid_declarativo` reproduce dos partes del pipeline con Lakeflow Declarative Pipelines, en el esquema aparte `vut_madrid_dlt`:

- **Licencias:** las reglas R15, R17 y R22 del T1 como *expectations* que descartan filas, R21 como aviso, y una tabla de cuarentena con el motivo.
- **SCD2 de anuncios** con `apply_changes` (AUTO CDC), sin escribir el `MERGE`.

Da exactamente lo mismo que el pipeline de notebooks: 1.031 licencias, 1.490 unidades, 0 en cuarentena, 39.370 versiones de anuncio y 30.472 vigentes (`docs/evidencias/pipeline_comparacion.csv`). Para crearlo: *Jobs & Pipelines → Create → ETL pipeline*, con los ajustes de `pipelines/vut_madrid_declarativo.yml`, y lanzarlo con **Full refresh**. No forma parte del Job, porque es una comparación entre dos formas de hacer lo mismo.

## Resultados de calidad (Trabajo 1)

Los resultados completos están en [`docs/informe_calidad.md`](docs/informe_calidad.md). Resumen:

- Se han identificado **55 problemas de calidad** y se han tratado con las reglas R01–R55.
- El índice de calidad del proyecto pasa de **80,81** (bronze) a **99,97** (silver).
- Con los datos reales, las 9 tablas de cuarentena quedan **vacías**: silver + cuarentena = bronze en todas las tablas.
- `05_reproceso_cuarentena` demuestra que el ciclo funciona: inyecta una fila defectuosa por motivo (R06, R13, R30 y R40), comprueba que cae en su cuarentena con su motivo exacto, la corrige, la reintegra con `MERGE` y verifica que repetirlo no duplica nada.

## Resultados del Trabajo 2

- **Los 51 controles de gold son correctos** en todas las ejecuciones del Job.
- **La carga es idempotente:** repetir un lote da 0 filas insertadas y 0 actualizadas en las 12 tablas del modelo, también con el Job en modo `incremental`.
- **El Job termina en verde en los dos modos** (`full` e `incremental`), en unos 20 minutos, y cada ejecución queda registrada en `pipeline_ejecuciones` (`docs/evidencias/`).
- **El `MERGE` de la SCD2, escrito a mano, da las mismas 39.370 versiones** que el motor AUTO CDC del pipeline declarativo.
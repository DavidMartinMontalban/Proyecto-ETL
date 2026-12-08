# Pisos turísticos y alquiler residencial en Madrid · Pipeline ETL

Trabajo 1 (ingesta y calidad) de *Extracción, Transformación y Carga* (CUNEF Universidad, curso 2026-27).

Pipeline en **Databricks Free Edition** (Delta Lake y Unity Catalog, esquema `workspace.vut_madrid`) con arquitectura *medallion*:

- **Bronze:** copia fiel de cada fuente, todo como texto, con linaje (`_source_file`, `_ingest_ts`).
- **Silver:** datos limpios y validados según un catálogo de reglas (R01–R55). Lo que no se puede corregir con seguridad no se borra: va a una tabla de **cuarentena** (`silver_<tabla>_cuarentena`) con el motivo (el ID de la regla).
- **Métricas de calidad** antes (bronze) y después (silver), e informe de calidad.

**Autores:** José Juan Torres Alcántara y David Martín Montalbán.

**Repositorio:** https://github.com/DavidMartinMontalban/Proyecto-ETL · **Versión entregada:** tag [`entrega-t1`](https://github.com/DavidMartinMontalban/Proyecto-ETL/releases/tag/entrega-t1)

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
| `notebooks/` | Los notebooks del pipeline (ver «Orden de ejecución») |
| `scripts/descarga_local.py` | Descarga en el ordenador los dos Excel del INE que Databricks Free Edition no puede bajar (solo usa la librería estándar de Python) |
| `docs/catalogo_reglas.md` | Catálogo de reglas de calidad R01–R55 |
| `docs/metricas_calidad.md` | Metodología de las métricas de calidad: dimensiones, cómo se mide cada una y cómo se agregan |
| `docs/informe_calidad.md` · `.pdf` | Informe de calidad (anexo de la memoria): perfilado, reglas, métricas antes y después y cuarentena |
| `docs/indice_calidad.png` | Gráfico del índice de calidad antes y después |
| `docs/memoria/` | Memoria del trabajo |
| `docs/diagramas/` | Diagramas del pipeline |

## Cómo ejecutarlo

**Requisitos:** - Este repositorio añadido como carpeta Git: *Workspace → Create → Git folder* → URL `https://github.com/DavidMartinMontalban/Proyecto-ETL` (es público, no pide credenciales). Para la versión entregada, cambia a la rama o tag `entrega-t1`.

**Antes de empezar (una sola vez):** el INE no permite la descarga desde Databricks Free Edition (error de certificado SSL). Hay que bajar los dos Excel en el ordenador y subirlos a mano:

1. Ejecuta `python scripts/descarga_local.py`. Deja en la carpeta actual `exp_viv_turistica_tabla5_NOV2025.xlsx` y `exp_viv_turistica_tabla5_MAY2026.xlsx`.
2. Ejecuta `00_config` (crea el esquema y los volúmenes).
3. En Databricks, ve a *Catalog → workspace → vut_madrid → raw → ine_viviendas_turisticas* y pulsa *Upload to this volume* para subir los dos ficheros con esos mismos nombres.

**Orden de ejecución.** Se ejecuta todo en orden numérico y, dentro de cada número, **primero la `a` y luego la `b`**:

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

### Ficheros que se descargan

Los notebooks `01a` y `01b` descargan los originales al volumen `raw` (`/Volumes/workspace/vut_madrid/raw/`). No hace falta subir nada salvo los dos Excel del paso 0. Si un fichero ya está en el volumen, no se vuelve a descargar (parámetro `REDESCARGAR`).

| Notebook | Fuente | Ruta en `raw/` | Formato |
|---|---|---|---|
| `01a` | Ayuntamiento · Distritos | `ayto_distritos/distritos.xlsx` | XLSX |
| `01a` | Ayuntamiento · Población por distrito y barrio | `ayto_poblacion/poblacion_distrito_barrio.csv` | CSV (`;`) |
| `01a` | Ayuntamiento · Viviendas de uso turístico | `ayto_licencias/viviendas_uso_turistico.xlsx` | XLSX |
| `01a` | Ayuntamiento · Calendario laboral 2024, 2025 y 2026 | `ayto_calendario/calendario_<año>.ics` | iCalendar |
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
- **`04_metricas_calidad`** muestra el índice de calidad del proyecto: 80,39 antes y 99,97 después. También comprueba que ninguna métrica empeora.
- **`05_reproceso_cuarentena`** termina con las copias borradas y las tablas reales intactas.

### Si algo falla

| Problema | Solución |
|---|---|
| `01b` no encuentra `exp_viv_turistica_tabla5_*.xlsx` | Falta el paso 0: sube los dos Excel a `raw/ine_viviendas_turisticas/` con esos nombres |
| Una descarga falla tras los 3 reintentos | El error dice la ruta exacta: descarga el fichero en el ordenador desde la URL de la tabla de fuentes, súbelo a esa ruta del volumen y vuelve a ejecutar el notebook |
| La API del INE no responde | Se usa la copia de `api_fallback/`. En la primera ejecución todavía no existe esa copia: espera unos minutos y vuelve a ejecutar |
| Un notebook da error por una tabla que no existe | No se ha ejecutado el anterior: sigue el orden de los pasos 1 a 9 |
| La descarga de una foto de Inside Airbnb da error 404 | La foto ya no está en la web de Inside Airbnb. Descárgala de la Release `datos-airbnb`, quítale la fecha del nombre (`listings.csv.gz` o `calendar.csv.gz`) y súbela a `raw/airbnb/<foto>/`, creando la carpeta con la fecha de la foto. Después vuelve a ejecutar `01b` |

Nota:

- Cada notebook se puede volver a ejecutar sin duplicar datos: las tablas bronze y silver se sobrescriben. Las tablas de registro (`ingesta_log`, `calidad_metricas` y `cuarentena_reproceso_log`) añaden una fila por ejecución con su fecha, para conservar el histórico.


## Parámetros

Se cambian en la celda indicada, sin tocar el resto del código:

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

## Resultados de calidad

Los resultados completos están en [`docs/informe_calidad.md`](docs/informe_calidad.md). Resumen:

- Se han identificado **55 problemas de calidad** y se han tratado con las reglas R01–R55.
- El índice de calidad del proyecto pasa de **80,39** (bronze) a **99,97** (silver).
- Con los datos reales, las 9 tablas de cuarentena quedan **vacías**: silver + cuarentena = bronze en todas las tablas.
- `05_reproceso_cuarentena` demuestra que el ciclo funciona: inyecta una fila defectuosa por motivo (R06, R13, R30 y R40), comprueba que cae en su cuarentena con su motivo exacto, la corrige, la reintegra con `MERGE` y verifica que repetirlo no duplica nada.

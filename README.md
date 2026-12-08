# Proyecto-ETL
## Trabajo ETL (CUNEF) - Pisos turísticos y alquiler residencial en Madrid · Pipeline ETL

Trabajo 1 (ingesta y calidad) de *Extracción, Transformación y Carga* (CUNEF Universidad, curso 2026-27).

Pipeline en **Databricks Free Edition** (Delta Lake y Unity Catalog, esquema `workspace.vut_madrid`) con arquitectura *medallion*:

- **Bronze:** copia fiel de cada fuente, todo como texto, con linaje (`_source_file`, `_ingest_ts`).
- **Silver:** datos limpios y validados según un catálogo de reglas (R01–R55). Lo que no se puede corregir con seguridad no se borra: va a una tabla de **cuarentena** (`silver_<tabla>_cuarentena`) con el motivo (el ID de la regla).
- **Métricas de calidad** antes (bronze) y después (silver), e informe de calidad.

**Autores:** José Juan Torres Alcántara y David Martín Montalban.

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
- **INE:** la licencia general de la información estadística de su web es CC BY 4.0 (ver su [aviso legal](https://www.ine.es/dyngs/AYU/index.htm?cid=125)). Hay que citar al INE como fuente.

Los ficheros originales no se incluyen en el repositorio: se descargan al volumen `raw` de Databricks al ejecutar los notebooks.

## Estructura del repositorio

| Ruta | Contenido |
|---|---|
| `notebooks/` | Los notebooks del pipeline (ver tabla siguiente) |
| `scripts/descarga_local.py` | Descarga en el ordenador los dos Excel del INE que Databricks Free Edition no puede bajar |
| `docs/informe_calidad.md` | Informe de calidad: problemas detectados, reglas, métricas antes y después |
| `docs/indice_calidad.png` | Gráfico del índice de calidad |

## Cómo ejecutarlo

**Requisitos:** una cuenta de Databricks Free Edition y este repositorio añadido como carpeta Git (*Workspace → Create → Git folder*). Cada persona trabaja en su propio workspace, así que el pipeline completo debe ejecutarse en el workspace donde se vaya a usar.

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

Notas:

- Ejecuta cada notebook completo (*Run all*) y espera a que termine antes de abrir el siguiente. Algunas celdas tardan varios minutos.
- Cada notebook se puede volver a ejecutar sin duplicar datos (las escrituras son idempotentes).
- `03a` y `03b` dependen de las tablas bronze de `01a` y `01b`; `05` depende de las silver y las cuarentenas de `03a` y `03b`.
- El notebook `05` trabaja solo sobre copias de las tablas, y al terminar comprueba que las tablas reales no se han tocado.

## Resultados de calidad

Los resultados completos están en [`docs/informe_calidad.md`](docs/informe_calidad.md). Resumen:

- Se han identificado **55 problemas de calidad** y se han resuelto con las reglas R01–R55.
- El índice de calidad del proyecto pasa de **80,39** (bronze) a **99,97** (silver).
- Con los datos reales, las 9 tablas de cuarentena quedan **vacías**: silver + cuarentena = bronze en todas las tablas.
- `05_reproceso_cuarentena` demuestra que el ciclo funciona: inyecta una fila defectuosa por motivo (R06, R13, R30 y R40), comprueba que cae en su cuarentena con su motivo exacto, la corrige, la reintegra con `MERGE` y verifica que repetirlo no duplica nada.

# Registro de decisiones

Cada decisión de diseño del proyecto queda anotada aquí con su motivo y la alternativa descartada.
Si una decisión cambia, no se borra: se añade una nueva que la sustituye.

| ID | Fecha | Decisión | Motivo | Alternativa descartada |
|---|---|---|---|---|
| D01 | 01/12/2026 | Dominio: pisos turísticos y alquiler residencial en Madrid | Combina fuentes de distinto formato y origen (API, ficheros, texto) y permite un histórico para SCD2 | Precios de carburantes (lo trabaja otro grupo) |
| D02 | 01/12/2026 | Un único esquema `workspace.vut_madrid` con volúmenes `raw` y `ops`; las capas se distinguen por prefijo de tabla (`bronze_`, `silver_`, `gold_`) | Sigue la estructura del notebook de setup de la asignatura y simplifica permisos | Un esquema por capa |
| D03 | 01/12/2026 | Siete fuentes: Inside Airbnb, INE alquiler (API), INE viviendas turísticas (API y XLSX), licencias, distritos, población y calendario laboral | Todas comprobadas el día 1: accesibles (HTTP 200) y con claves para cruzarse por distrito | Fuentes sin código de distrito o barrio |
| D04 | 01/12/2026 | El maestro de barrios sale del CSV de población (131 barrios con código) | El fichero de barrios del portal sólo contenía metadatos, no datos | Fichero de barrios municipales |
| D05 | 01/12/2026 | Cuatro fotos trimestrales de Airbnb (14/12/2025, 24/03/2026, 20/06/2026, 17/09/2026); el calendario, sólo de la última | Las fotos permiten construir el histórico SCD2 de anuncios; el calendario ocupa 8,4 M de filas por foto | Una única foto |
| D06 | 01/12/2026 | La fecha de la foto (`_snapshot_date`) se toma del nombre de la carpeta | `last_scraped` abarca varios días dentro de una misma foto | Usar `last_scraped` |
| D07 | 01/12/2026 | Bronze guarda todo como texto, más `_source_file` y `_ingest_ts`; los esquemas distintos se unen con `unionByName(allowMissingColumns=True)` | La foto de diciembre no trae las 5 columnas `price_quote_*` (schema drift) | Forzar un esquema común en la lectura |
| D08 | 01/12/2026 | P3 se reformula: oferta anunciada (Airbnb, vivienda entera con menos de 30 noches) frente a oferta oficial (INE). Emparejamiento: INE nov-2025 con Airbnb dic-2025 e INE may-2026 con Airbnb jun-2026 | Airbnb supera la cifra del INE (13.903 frente a 10.836), así que no puede tratarse como un subconjunto | Calcular «% de la oferta del INE que está en Airbnb» |
| D09 | 01/12/2026 | Los datos no se suben a Git: viven en el volumen `raw`. Sólo se versionan muestras pequeñas en `muestras/` | Tamaño de los ficheros y buenas prácticas | Subir los datos al repositorio |
| D10 | 01/12/2026 | Una rama por tarea; todo entra en `main` mediante Pull Request revisado por el compañero | Forma de trabajo de la asignatura | Commits directos a `main` |
| D11 | 02/12/2026 | Reparto de la extracción: David hace `01b` (F1, F2, F3) y las utilidades comunes; el compañero hace `01a` (F5, F6, F4, F7). `01a` y `01b` empiezan con las mismas celdas de configuración y utilidades, como en los notebooks de clase | Equilibramos la carga | Invertir los roles |
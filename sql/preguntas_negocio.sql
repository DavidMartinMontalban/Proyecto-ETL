-- =====================================================================================
-- Preguntas de negocio · Pisos turísticos y alquiler residencial en Madrid
-- Autores: José Juan Torres Alcántara y David Martín Montalbán
--
-- Consultas sobre el modelo gold siendo mismas consultas de los notebooks 10a_consultas_anuncios y 10b_consultas_contexto, donde se explica cada pregunta y se interpretan los resultados.
-- Los resultados de cada consulta están en docs/evidencias/.
-- P3 y P4 usan la vista vw_contexto_distrito, que crea el notebook 10b_consultas_contexto.
-- =====================================================================================

USE CATALOG workspace;
USE SCHEMA vut_madrid;

-- P1.1 · Anfitriones y anuncios por tramo de anfitrión en Madrid en la última foto
WITH foto AS (
  SELECT * FROM fact_anuncio_foto WHERE fecha_foto = (SELECT MAX(fecha_foto) FROM fact_anuncio_foto)
),
anfitriones AS (
  SELECT sk_anfitrion, SUM(n_anuncios) AS anuncios,
         CASE WHEN SUM(n_anuncios) = 1 THEN '1' WHEN SUM(n_anuncios) < 10 THEN '2-9' ELSE '10+' END AS tramo
  FROM foto GROUP BY sk_anfitrion
)
SELECT tramo,
       COUNT(*) AS anfitriones,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_anfitriones,
       SUM(anuncios) AS anuncios,
       ROUND(100 * SUM(anuncios) / SUM(SUM(anuncios)) OVER (), 2) AS pct_anuncios
FROM anfitriones
GROUP BY tramo
ORDER BY CASE tramo WHEN '1' THEN 1 WHEN '2-9' THEN 2 ELSE 3 END;

-- P1.2 · Porcentaje de anuncios de cada tramo por distrito en Madrid
WITH foto AS (
  SELECT * FROM fact_anuncio_foto WHERE fecha_foto = (SELECT MAX(fecha_foto) FROM fact_anuncio_foto)
),
tramos AS (
  SELECT sk_anfitrion,
         CASE WHEN SUM(n_anuncios) = 1 THEN '1' WHEN SUM(n_anuncios) < 10 THEN '2-9' ELSE '10+' END AS tramo
  FROM foto GROUP BY sk_anfitrion
)
SELECT g.distrito,
       SUM(f.n_anuncios) AS anuncios,
       ROUND(100 * SUM(CASE WHEN t.tramo = '1'   THEN f.n_anuncios END) / SUM(f.n_anuncios), 2) AS pct_tramo_1,
       ROUND(100 * SUM(CASE WHEN t.tramo = '2-9' THEN f.n_anuncios END) / SUM(f.n_anuncios), 2) AS pct_tramo_2_9,
       ROUND(100 * SUM(CASE WHEN t.tramo = '10+' THEN f.n_anuncios END) / SUM(f.n_anuncios), 2) AS pct_tramo_10_mas,
       ROUND(100 * SUM(f.n_anuncios) / SUM(SUM(f.n_anuncios)) OVER (), 2) AS pct_madrid
FROM foto f
JOIN tramos t USING (sk_anfitrion)
JOIN dim_geografia g USING (sk_geografia)
GROUP BY g.distrito
ORDER BY pct_tramo_10_mas DESC;

-- P1.3 · Top 10 de anfitriones por número de anuncios en la última foto
WITH foto AS (
  SELECT * FROM fact_anuncio_foto WHERE fecha_foto = (SELECT MAX(fecha_foto) FROM fact_anuncio_foto)
),
ranking AS (
  SELECT a.host_id,
         SUM(f.n_anuncios) AS anuncios,
         COUNT(DISTINCT g.distrito) AS distritos,
         RANK() OVER (ORDER BY SUM(f.n_anuncios) DESC) AS puesto,
         SUM(SUM(f.n_anuncios)) OVER () AS total_madrid
  FROM foto f
  JOIN dim_anfitrion a USING (sk_anfitrion)
  JOIN dim_geografia g USING (sk_geografia)
  GROUP BY a.host_id
)
SELECT puesto, host_id, anuncios, distritos,
       ROUND(100 * anuncios / total_madrid, 2) AS pct_madrid,
       ROUND(100 * SUM(anuncios) OVER (ORDER BY puesto, host_id) / total_madrid, 2) AS pct_acumulado
FROM ranking
WHERE puesto <= 10
ORDER BY puesto, host_id;


-- P2.1 · Anuncios por categoría de licencia en la última foto con su peso y perfil de vivienda completa y corta estancia
WITH foto AS (
  SELECT * FROM fact_anuncio_foto WHERE fecha_foto = (SELECT MAX(fecha_foto) FROM fact_anuncio_foto)
)
SELECT a.licencia_categoria,
       SUM(f.n_anuncios) AS anuncios,
       ROUND(100 * SUM(f.n_anuncios) / SUM(SUM(f.n_anuncios)) OVER (), 2) AS pct_madrid,
       ROUND(100 * SUM(f.es_vivienda_completa) / SUM(f.n_anuncios), 2) AS pct_vivienda_completa,
       ROUND(100 * SUM(f.es_corta_estancia) / SUM(f.n_anuncios), 2) AS pct_corta_estancia,
       SUM(f.es_vivienda_completa * f.es_corta_estancia) AS completa_y_corta
FROM foto f
JOIN dim_anuncio a USING (sk_anuncio)
GROUP BY a.licencia_categoria
ORDER BY anuncios DESC;

-- P2.2 · Cruce entre hechos por distrito de anuncios que necesitan licencia, los de vivienda completa y corta estancia, frente a viviendas con licencia municipal
WITH foto AS (
  SELECT * FROM fact_anuncio_foto WHERE fecha_foto = (SELECT MAX(fecha_foto) FROM fact_anuncio_foto)
),
anuncios AS (
  SELECT g.cod_distrito, g.distrito,
         SUM(f.n_anuncios) AS anuncios,
         SUM(f.es_vivienda_completa * f.es_corta_estancia) AS anuncios_vut
  FROM foto f JOIN dim_geografia g USING (sk_geografia)
  GROUP BY g.cod_distrito, g.distrito
),
licencias AS (
  SELECT d.cod_distrito, SUM(l.n_licencias) AS licencias, SUM(l.unidades_vut) AS viviendas_con_licencia
  FROM fact_licencia_vut l JOIN dim_distrito d USING (sk_distrito)
  GROUP BY d.cod_distrito
)
SELECT a.distrito, a.anuncios, a.anuncios_vut,
       COALESCE(l.licencias, 0) AS licencias,
       COALESCE(l.viviendas_con_licencia, 0) AS viviendas_con_licencia,
       ROUND(a.anuncios_vut / NULLIF(l.viviendas_con_licencia, 0), 2) AS anuncios_vut_por_vivienda_con_licencia
FROM anuncios a
LEFT JOIN licencias l USING (cod_distrito)
ORDER BY anuncios_vut_por_vivienda_con_licencia DESC NULLS FIRST;


-- P3.1 · Anuncios de vivienda completa y corta estancia por vivienda turística del INE, por distrito
WITH anu AS (
  SELECT g.cod_distrito,
         SUM(CASE WHEN f.fecha_foto = DATE'2025-12-14' AND f.es_vivienda_completa = 1 AND f.es_corta_estancia = 1 THEN f.n_anuncios ELSE 0 END) AS anuncios_2025_12,
         SUM(CASE WHEN f.fecha_foto = DATE'2026-06-20' AND f.es_vivienda_completa = 1 AND f.es_corta_estancia = 1 THEN f.n_anuncios ELSE 0 END) AS anuncios_2026_06
  FROM fact_anuncio_foto f
  JOIN dim_geografia g ON g.sk_geografia = f.sk_geografia
  GROUP BY g.cod_distrito)
SELECT c.cod_distrito, c.distrito,
       a.anuncios_2025_12, c.viviendas_ine_2025m11,
       ROUND(a.anuncios_2025_12 / c.viviendas_ine_2025m11, 2) AS anuncios_por_vivienda_2025,
       a.anuncios_2026_06, c.viviendas_ine_2026m05,
       ROUND(a.anuncios_2026_06 / c.viviendas_ine_2026m05, 2) AS anuncios_por_vivienda_2026
FROM vw_contexto_distrito c
JOIN anu a ON a.cod_distrito = c.cod_distrito
UNION ALL
SELECT NULL, 'Madrid (total)', SUM(a.anuncios_2025_12), SUM(c.viviendas_ine_2025m11),
       ROUND(SUM(a.anuncios_2025_12) / SUM(c.viviendas_ine_2025m11), 2),
       SUM(a.anuncios_2026_06), SUM(c.viviendas_ine_2026m05),
       ROUND(SUM(a.anuncios_2026_06) / SUM(c.viviendas_ine_2026m05), 2)
FROM vw_contexto_distrito c
JOIN anu a ON a.cod_distrito = c.cod_distrito
ORDER BY anuncios_por_vivienda_2026 DESC NULLS LAST;

-- P3.2 · Viviendas turísticas del INE por 1.000 habitantes, por distrito, con ranking
SELECT cod_distrito, distrito, viviendas_ine_2026m05, habitantes_2026, viv_ine_por_1000_hab, ranking_densidad
FROM (SELECT cod_distrito, distrito, viviendas_ine_2026m05, habitantes_2026, viv_ine_por_1000_hab,
             RANK() OVER (ORDER BY viv_ine_por_1000_hab DESC) AS ranking_densidad
      FROM vw_contexto_distrito)
UNION ALL
SELECT NULL, 'Madrid (total)', SUM(viviendas_ine_2026m05), SUM(habitantes_2026),
       ROUND(SUM(viviendas_ine_2026m05) / SUM(habitantes_2026) * 1000, 2), NULL
FROM vw_contexto_distrito
ORDER BY ranking_densidad NULLS LAST;


-- P4.1 · Ranking de densidad turística frente a ranking de subida del alquiler 2015-2024, por distrito
SELECT cod_distrito, distrito,
       viv_ine_por_1000_hab, ranking_densidad,
       variacion_anual_2024, variacion_acumulada_2015_2024, ranking_variacion,
       ranking_densidad - ranking_variacion AS diferencia_posiciones
FROM (SELECT cod_distrito, distrito, viv_ine_por_1000_hab, variacion_anual_2024, variacion_acumulada_2015_2024,
             RANK() OVER (ORDER BY viv_ine_por_1000_hab DESC) AS ranking_densidad,
             RANK() OVER (ORDER BY variacion_acumulada_2015_2024 DESC) AS ranking_variacion
      FROM vw_contexto_distrito)
ORDER BY ranking_densidad;


-- P5.1 · Altas, bajas y cambios entre fotos consecutivas en Madrid
WITH fotos AS (
  SELECT fecha_foto,
         LAG(fecha_foto)  OVER (ORDER BY fecha_foto) AS foto_anterior,
         LEAD(fecha_foto) OVER (ORDER BY fecha_foto) AS foto_siguiente
  FROM (SELECT DISTINCT fecha_foto FROM fact_anuncio_foto)
),
presencia AS (
  SELECT f.id_anuncio, f.fecha_foto, p.foto_anterior, p.foto_siguiente,
         LAG(f.fecha_foto)  OVER (PARTITION BY f.id_anuncio ORDER BY f.fecha_foto) AS presente_antes,
         LEAD(f.fecha_foto) OVER (PARTITION BY f.id_anuncio ORDER BY f.fecha_foto) AS presente_despues
  FROM fact_anuncio_foto f JOIN fotos p USING (fecha_foto)
),
altas AS (
  SELECT fecha_foto, COUNT(*) AS altas FROM presencia
  WHERE foto_anterior IS NOT NULL AND (presente_antes IS NULL OR presente_antes <> foto_anterior)
  GROUP BY fecha_foto
),
bajas AS (
  SELECT foto_siguiente AS fecha_foto, COUNT(*) AS bajas FROM presencia
  WHERE foto_siguiente IS NOT NULL AND (presente_despues IS NULL OR presente_despues <> foto_siguiente)
  GROUP BY foto_siguiente
),
versiones AS (
  SELECT *,
         LAG(valido_desde)       OVER w AS desde_anterior,
         LAG(host_id)            OVER w AS host_anterior,
         LAG(tipo_alojamiento)   OVER w AS alojamiento_anterior,
         LAG(tipo_propiedad)     OVER w AS propiedad_anterior,
         LAG(licencia_categoria) OVER w AS licencia_anterior,
         LAG(codigo_nacional)    OVER w AS nacional_anterior,
         LAG(codigo_regional)    OVER w AS regional_anterior
  FROM dim_anuncio
  WHERE sk_anuncio <> -1
  WINDOW w AS (PARTITION BY id_anuncio ORDER BY valido_desde)
),
cambios AS (
  SELECT valido_desde AS fecha_foto,
         COUNT(*) AS versiones_nuevas,
         SUM(CASE WHEN NOT (host_id <=> host_anterior) THEN 1 ELSE 0 END) AS cambio_anfitrion,
         SUM(CASE WHEN NOT (tipo_alojamiento <=> alojamiento_anterior AND tipo_propiedad <=> propiedad_anterior)
                  THEN 1 ELSE 0 END) AS cambio_tipo,
         SUM(CASE WHEN NOT (licencia_categoria <=> licencia_anterior AND codigo_nacional <=> nacional_anterior
                            AND codigo_regional <=> regional_anterior) THEN 1 ELSE 0 END) AS cambio_licencia
  FROM versiones
  WHERE desde_anterior IS NOT NULL
  GROUP BY valido_desde
),
anuncios AS (
  SELECT fecha_foto, SUM(n_anuncios) AS anuncios FROM fact_anuncio_foto GROUP BY fecha_foto
)
SELECT p.foto_anterior, p.fecha_foto, a.anuncios, al.altas, b.bajas, al.altas - b.bajas AS saldo,
       c.versiones_nuevas, c.cambio_anfitrion, c.cambio_tipo, c.cambio_licencia
FROM fotos p
JOIN anuncios a USING (fecha_foto)
JOIN altas al USING (fecha_foto)
JOIN bajas b USING (fecha_foto)
JOIN cambios c USING (fecha_foto)
WHERE p.foto_anterior IS NOT NULL
ORDER BY p.fecha_foto;

-- P5.2 · Altas, bajas y cambios acumulados de la primera a la última foto por distrito
WITH fotos AS (
  SELECT fecha_foto,
         LAG(fecha_foto)  OVER (ORDER BY fecha_foto) AS foto_anterior,
         LEAD(fecha_foto) OVER (ORDER BY fecha_foto) AS foto_siguiente
  FROM (SELECT DISTINCT fecha_foto FROM fact_anuncio_foto)
),
presencia AS (
  SELECT f.id_anuncio, f.fecha_foto, f.sk_geografia, p.foto_anterior, p.foto_siguiente,
         LAG(f.fecha_foto)  OVER (PARTITION BY f.id_anuncio ORDER BY f.fecha_foto) AS presente_antes,
         LEAD(f.fecha_foto) OVER (PARTITION BY f.id_anuncio ORDER BY f.fecha_foto) AS presente_despues
  FROM fact_anuncio_foto f JOIN fotos p USING (fecha_foto)
),
altas AS (
  SELECT sk_geografia, COUNT(*) AS altas FROM presencia
  WHERE foto_anterior IS NOT NULL AND (presente_antes IS NULL OR presente_antes <> foto_anterior)
  GROUP BY sk_geografia
),
bajas AS (
  SELECT sk_geografia, COUNT(*) AS bajas FROM presencia
  WHERE foto_siguiente IS NOT NULL AND (presente_despues IS NULL OR presente_despues <> foto_siguiente)
  GROUP BY sk_geografia
),
versiones AS (
  SELECT *,
         LAG(valido_desde)       OVER w AS desde_anterior,
         LAG(host_id)            OVER w AS host_anterior,
         LAG(licencia_categoria) OVER w AS licencia_anterior,
         LAG(codigo_nacional)    OVER w AS nacional_anterior,
         LAG(codigo_regional)    OVER w AS regional_anterior
  FROM dim_anuncio
  WHERE sk_anuncio <> -1
  WINDOW w AS (PARTITION BY id_anuncio ORDER BY valido_desde)
),
cambios AS (
  SELECT f.sk_geografia,
         COUNT(*) AS versiones_nuevas,
         SUM(CASE WHEN NOT (v.host_id <=> v.host_anterior) THEN 1 ELSE 0 END) AS cambio_anfitrion,
         SUM(CASE WHEN NOT (v.licencia_categoria <=> v.licencia_anterior AND v.codigo_nacional <=> v.nacional_anterior
                            AND v.codigo_regional <=> v.regional_anterior) THEN 1 ELSE 0 END) AS cambio_licencia
  FROM versiones v
  JOIN fact_anuncio_foto f ON f.sk_anuncio = v.sk_anuncio AND f.fecha_foto = v.valido_desde
  WHERE v.desde_anterior IS NOT NULL
  GROUP BY f.sk_geografia
)
SELECT g.distrito,
       SUM(al.altas) AS altas, SUM(b.bajas) AS bajas, SUM(al.altas) - SUM(b.bajas) AS saldo,
       SUM(c.versiones_nuevas) AS versiones_nuevas, SUM(c.cambio_anfitrion) AS cambio_anfitrion,
       SUM(c.cambio_licencia) AS cambio_licencia
FROM dim_geografia g
LEFT JOIN altas al USING (sk_geografia)
LEFT JOIN bajas b USING (sk_geografia)
LEFT JOIN cambios c USING (sk_geografia)
WHERE g.sk_geografia <> -1
GROUP BY g.distrito
ORDER BY saldo;

-- P5.3 · Cómo era el anuncio 12745724 el 2026-07-01 frente a su versión vigente

SELECT 'A 2026-07-01' AS momento, id_anuncio, host_id, tipo_propiedad, licencia_categoria, codigo_nacional,
       valido_desde, valido_hasta
FROM dim_anuncio
WHERE id_anuncio = 12745724 AND DATE'2026-07-01' >= valido_desde AND DATE'2026-07-01' < valido_hasta
UNION ALL
SELECT 'Versión vigente', id_anuncio, host_id, tipo_propiedad, licencia_categoria, codigo_nacional,
       valido_desde, valido_hasta
FROM dim_anuncio
WHERE id_anuncio = 12745724 AND es_actual
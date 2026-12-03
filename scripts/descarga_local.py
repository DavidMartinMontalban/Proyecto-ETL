"""Descargar desde el ordenador local los ficheros
que Databricks Free Edition no puede descargar.
Uso: python descarga_local.py  → deja los ficheros en la carpeta actual para subirlos al volumen."""

import urllib.request

FICHEROS = {
    "exp_viv_turistica_tabla5_NOV2025.xlsx":
        "https://www.ine.es/experimental/viv_turistica/exp_viv_turistica_tabla5_NOV2025.xlsx?nocab=1",
    "exp_viv_turistica_tabla5_MAY2026.xlsx":
        "https://www.ine.es/experimental/viv_turistica/exp_viv_turistica_tabla5_MAY2026.xlsx?nocab=1",
}

for nombre, url in FICHEROS.items():
    peticion = urllib.request.Request(url, headers={"User-Agent": "cunef-etl-curso"})
    with urllib.request.urlopen(peticion, timeout=60) as resp:
        with open(nombre, "wb") as fh:
            fh.write(resp.read())
    print("Descargado:", nombre)
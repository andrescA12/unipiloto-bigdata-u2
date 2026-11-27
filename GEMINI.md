# Contexto del Proyecto — Unidad 2: Preparación y Limpieza de Datos (UniPiloto)

## 1. Objetivo y Contexto Académico
- **Programa:** Especialización en Inteligencia Artificial — Universidad Piloto de Colombia.
- **Actividad:** Unidad 2 — Preparación y limpieza de datos (enfoque en calidad, veracidad, gobernanza y preparación para análisis descriptivo y predictivo).
- **Equipo:** Andrés y Camilo.
- **Flujo de trabajo acordado:** Híbrido (**Antigravity + GitHub → Databricks Free Edition → Power BI Desktop**).

## 2. Rúbrica de Evaluación (Pesos Obligatorios)
Toda decisión técnica, código y documento debe optimizar estos 5 criterios:
1. Exploración y análisis inicial de los datos: **10%**
2. Aplicación de técnicas de limpieza y transformación: **15%**
3. Validación de la calidad de los datos (Antes vs. Después): **30%** *(mayor peso)*
4. Reporte técnico y documentación: **20%**
5. Organización y presentación del informe: **25%**

## 3. Entregables Finales
- **Informe técnico:** PDF o Word, entre **3 y 5 páginas**, con introducción, desarrollo y conclusiones, lenguaje técnico, capturas del antes/después, tablas comparativas y citas en **formato APA 7.ª edición**.
- **Dataset final limpio:** Archivos `.csv` exportados desde Capa Oro.
- **Código fuente:** Notebook `.ipynb` bien comentado y estructurado en PySpark.
- **Anexo analítico:** Tablero en Power BI (`.pbix`) con 2 páginas (Auditoría de Calidad + Análisis Comercial).

## 4. Dataset Seleccionado
- **Nombre:** Online Retail II (~1,067,371 transacciones reales, 2009–2011).
- **Archivo fuente:** `online_retail_II.csv` (Kaggle: `mashlyn/online-retail-ii-uci`).
- **Cita APA obligatoria:** Chen, D. (2019). *Online Retail II* [Conjunto de datos]. UCI Machine Learning Repository. https://doi.org/10.24432/C5CG6D
- **Regla Git:** NUNCA subir archivos de `data/` a GitHub (el CSV pesa ~90 MB).

## 5. Arquitectura Técnica (Databricks Free Edition + Medallón)
- **Entorno:** Databricks Free Edition con cómputo **Serverless** y **Unity Catalog**.
- **Catálogo / Esquema / Volumen:**
  - Catálogo: `workspace`
  - Esquema: `retail_u2`
  - Volumen: `/Volumes/workspace/retail_u2/datos/`
  - CSV crudo: `/Volumes/workspace/retail_u2/datos/online_retail_II.csv`
  - Exportaciones: `/Volumes/workspace/retail_u2/datos/exports/`
- **Capas Delta Lake:**
  - **Bronce:** `bronze_online_retail` (carga cruda como texto, renombrando `Customer ID` → `CustomerID`, sin alterar valores).
  - **Plata:**
    - `silver_ventas`: deduplicado, textos en mayúscula/limpios, países homologados (`EIRE`→`Ireland`, `RSA`→`South Africa`, `USA`→`United States`, `Unspecified`→`No Especificado`), `CustomerID` nulo imputado a `-1` (`TipoCliente = "Invitado"`), `TotalVenta = round(Quantity * Price, 2)`, bandera `EsOutlierModeradoIQR` (método IQR).
    - `silver_devoluciones`: facturas con prefijo `'C'` o `Quantity < 0`.
    - `silver_cuarentena`: precios/cantidades `<= 0` o nulos, `StockCode` que no cumplan regex `^[0-9]{5}[A-Za-z]*$`, y outliers extremos (`TotalVenta > P99.9`).
    - **Regla de conciliación obligatoria:** `Bronce = Duplicados + Devoluciones + Cuarentena + Silver Ventas` (diferencia = 0).
  - **Auditoría:** `auditoria_calidad` (métricas Antes vs. Después) y `auditoria_distribucion`.
  - **Oro:** `gold_fact_ventas`, `gold_dim_productos` y `gold_dim_clientes_rfm` (con Recencia, Frecuencia, Valor Monetario y normalización Min-Max 0–1 para modelos predictivos).

## 6. Reglas para el Agente en Antigravity
- Escribir todo el código PySpark usando **exclusivamente la API de DataFrames** (`pyspark.sql.functions`), 100% compatible con Databricks Serverless (no usar `sparkContext`, RDDs ni `dbfs:/`).
- Comentar cada celda del notebook explicando el *qué* y el *porqué* de negocio/calidad para facilitar la evaluación.
- Incluir validaciones automáticas (`assert`) sobre Capa Plata antes de construir Capa Oro.
- Mantener redacción en español técnico, claro, directo y sin relleno; conectar el informe con los conceptos de la Unidad 1 (5V: Volumen, Veracidad, Valor; Gobernanza de datos; Apache Spark, Databricks y Power BI).
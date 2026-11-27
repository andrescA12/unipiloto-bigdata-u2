# Unidad 2: Preparación y Limpieza de Datos — Online Retail II (UniPiloto)

Proyecto práctico de la **Especialización en Inteligencia Artificial (Universidad Piloto de Colombia)** orientado a la ingeniería, limpieza, auditoría de calidad y estructuración analítica del conjunto de datos real **Online Retail II** (~1.067.371 transacciones, 2009–2011).

- **Equipo:** Andrés y Camilo
- **Flujo de trabajo híbrido:** Antigravity + GitHub → Databricks Free Edition (Serverless + Unity Catalog) → Power BI Desktop
- **Fuente del dataset (APA 7.ª ed.):** Chen, D. (2019). *Online Retail II* [Conjunto de datos]. UCI Machine Learning Repository. https://doi.org/10.24432/C5CG6D

---

## 1. Arquitectura Medallón y Regla de Conciliación

El pipeline está implementado en **PySpark** (exclusivamente API de DataFrames `pyspark.sql.functions`, 100 % compatible con **Databricks Serverless**) sobre **Delta Lake** y **Unity Catalog** (`workspace.retail_u2`):

```text
online_retail_II.csv (Volumen UC)
        │
        ▼
┌──────────────────────────────┐
│ CAPA BRONCE (Datos Crudos)   │  bronze_online_retail (ingesta intacta como texto)
└──────────────┬───────────────┘
               │ Deduplicación + Tipado ANSI-safe + Reglas excluyentes
               ▼
┌──────────────────────────────┐
│ CAPA PLATA (Limpieza/Control)│  • silver_ventas (ventas válidas + bandera IQR)
│                              │  • silver_devoluciones (prefijo 'C' o Quantity < 0)
│                              │  • silver_cuarentena (<=0, no-SKU, nulos, > P99.9)
└──────────────┬───────────────┘
               │ Validaciones automáticas (assert) + Auditoría Antes vs. Después
               ▼
┌──────────────────────────────┐
│ CAPA AUDITORÍA               │  • auditoria_calidad
│                              │  • auditoria_distribucion
└──────────────┬───────────────┘
               │ Modelado Dimensional + Ingeniería de Características (RFM)
               ▼
┌──────────────────────────────┐
│ CAPA ORO (Esquema Estrella)  │  • gold_fact_ventas
│                              │  • gold_dim_productos
│                              │  • gold_dim_clientes_rfm (Min-Max 0–1)
└──────────────┬───────────────┘
               │ Exportación a CSV (/Volumes/workspace/retail_u2/datos/exports/)
               ▼
       Power BI Desktop (.pbix) — Auditoría de Calidad + Análisis Comercial y RFM
```

> **Regla de conciliación obligatoria (verificada con `assert`):**  
> `Bronce = Duplicados Eliminados + Devoluciones + Cuarentena + Silver Ventas` (**diferencia = 0**).

---

## 2. Estructura del Repositorio

```text
unipiloto-bigdata-u2/
├── GEMINI.md                                   # Contexto técnico, rúbrica y reglas del proyecto
├── README.md                                   # Esta guía operativa
├── .gitignore                                  # Excluye datasets pesados (~90 MB), CSV/XLSX y temporales
├── notebooks/
│   └── 01_limpieza_online_retail_u2.ipynb      # Pipeline PySpark Medallón (Celdas 1 a 6)
├── docs/
│   ├── guia_powerbi_dax.md                     # Modelo estrella, medidas DAX y diseño de 2 páginas
│   ├── informe_tecnico_u2.md                   # Plantilla del informe técnico (3–5 págs., APA 7.ª ed.)
│   ├── capturas/                               # Evidencias Antes/Después (Databricks y Power BI)
│   └── referencias/                            # Rúbrica y guía oficial de la Unidad 2
├── powerbi/                                    # Archivo final del tablero (.pbix)
└── data/                                       # Ignorado por Git (solo .gitkeep versionados)
    ├── raw/                                    # Copia local de online_retail_II.csv
    └── exports/                                # 5 archivos CSV descargados desde Databricks
```

---

## 3. Guía Paso a Paso para Camilo (Configuración y Ejecución)

### Paso 1. Clonar el repositorio en tu equipo
```bash
git clone <URL_DEL_REPOSITORIO_EN_GITHUB>
cd unipiloto-bigdata-u2
```

### Paso 2. Descargar el dataset crudo (sin subirlo a Git)
1. Descarga `online_retail_II.csv` desde Kaggle: `mashlyn/online-retail-ii-uci` (también disponible como `.xlsx` en UCI Machine Learning Repository).
2. Guarda una copia local en `data/raw/online_retail_II.csv` (Git lo ignorará automáticamente gracias a `.gitignore`).

### Paso 3. Crear el esquema y el volumen en Databricks Free Edition
1. Inicia sesión en **Databricks Free Edition** y abre **SQL Editor** (o una celda SQL en un notebook conectado a cómputo **Serverless**).
2. Ejecuta los siguientes comandos para crear el esquema y el volumen en Unity Catalog:
   ```sql
   CREATE SCHEMA IF NOT EXISTS workspace.retail_u2;
   CREATE VOLUME IF NOT EXISTS workspace.retail_u2.datos;
   ```
3. Ve al menú izquierdo **Catalog** → `workspace` → `retail_u2` → **Volumes** → `datos`.
4. Haz clic en **Upload to this volume** y sube el archivo `online_retail_II.csv`.
   - Verifica que la ruta final sea exactamente:  
     `/Volumes/workspace/retail_u2/datos/online_retail_II.csv`

### Paso 4. Conectar este repositorio como Git Folder en Databricks
1. En el menú izquierdo de Databricks, entra a **Workspace** → **Users** → `<tu_correo>`.
2. Haz clic en **Create** → **Git folder**.
3. Pega la URL HTTPS de este repositorio de GitHub (ej. `https://github.com/<usuario>/unipiloto-bigdata-u2.git`), selecciona **GitHub** como proveedor y haz clic en **Create Git folder**.
4. Abre el notebook `notebooks/01_limpieza_online_retail_u2.ipynb`.
5. En la esquina superior derecha, asegúrate de seleccionar cómputo **Serverless** y haz clic en **Run all**.

### Paso 5. Tomar evidencias y descargar los CSV para Power BI Desktop
1. Durante la ejecución del notebook:
   - En la **Celda 2** (`display(df_b)`), abre la pestaña **Data Profile** y toma captura del diagnóstico **Antes** (`docs/capturas/`).
   - En la **Celda 4** (`display(df_s)`), abre **Data Profile** y toma captura del estado **Después** (`docs/capturas/`).
   - Anota las métricas de las tablas `auditoria_calidad` y `auditoria_distribucion` para completar `docs/informe_tecnico_u2.md`.
2. Ve en Databricks a **Catalog** → `workspace` → `retail_u2` → **Volumes** → `datos` → carpeta `exports/`.
3. Descarga los **5 archivos CSV** generados por la Celda 6 y guárdalos en tu carpeta local `data/exports/`:
   - `gold_fact_ventas.csv`
   - `gold_dim_productos.csv`
   - `gold_dim_clientes_rfm.csv`
   - `auditoria_calidad.csv`
   - `auditoria_distribucion.csv`
4. Abre **Power BI Desktop**, carga los 5 archivos CSV y sigue el paso a paso de relaciones, DAX y diseño en [docs/guia_powerbi_dax.md](docs/guia_powerbi_dax.md).

---

## 4. Documentación del Proyecto
- **Pipeline PySpark:** [notebooks/01_limpieza_online_retail_u2.ipynb](notebooks/01_limpieza_online_retail_u2.ipynb)
- **Guía de Power BI y DAX:** [docs/guia_powerbi_dax.md](docs/guia_powerbi_dax.md)
- **Plantilla de Informe Técnico (APA 7.ª ed.):** [docs/informe_tecnico_u2.md](docs/informe_tecnico_u2.md)

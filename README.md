# Unidad 2: Preparación y Limpieza de Datos — Online Retail II (Big Data — UniPiloto)

Proyecto práctico del módulo **Big Data (CSE10C2)** de la **Especialización en Inteligencia Artificial (Universidad Piloto de Colombia)** orientado a la ingeniería, limpieza, auditoría de calidad y estructuración analítica del conjunto de datos real **Online Retail II** (1.067.371 transacciones, 2009–2011).

- **Equipo:** Equipo de trabajo Big Data 14
  - Daniel Felipe Rodríguez
  - Juan Camilo Vega
  - Andrés Camilo Rojas Pinto
  - Karen Linares
- **Módulo:** Big Data (CSE10C2) — **Docente:** Sergio David Diaz Veru
- **Flujo de trabajo:** GitHub → Databricks Free Edition (Serverless + Unity Catalog) → Power BI Desktop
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
├── README.md                                   # Esta guía operativa
├── .gitignore                                  # Excluye datasets pesados (~90 MB), CSV/XLSX y temporales
├── notebooks/
│   └── 01_limpieza_online_retail_u2.ipynb      # Pipeline PySpark Medallón (Celdas 1 a 6)
├── docs/
│   ├── Informe_Tecnico_U2_Equipo_BigData_14.pdf    # Entregable principal (APA 7.ª ed. + Anexos)
│   ├── Informe_Tecnico_U2_Equipo_BigData_14.docx   # Versión editable en Microsoft Word
│   ├── guia_powerbi_dax.md                         # Modelo estrella, medidas DAX y diseño del tablero
│   ├── informe_tecnico_u2.md                       # Fuente Markdown del informe técnico
│   ├── capturas/                                   # Evidencias Antes/Después (Databricks y Power BI)
│   └── referencias/                                # Rúbrica y guía oficial de la Unidad 2
├── powerbi/
│   ├── tablero_online_retail_u2.pbix               # Tablero interactivo autocontenido (4 vistas)
│   └── tablero_online_retail_u2.pbip               # Proyecto PBIR versionado en Git
└── data/                                       # Ignorado por Git (solo .gitkeep versionados)
    ├── raw/                                    # Copia local de online_retail_II.xlsx o .csv
    └── exports/                                # 5 archivos CSV descargados desde Databricks
```

---

## 3. Guía Paso a Paso para el Equipo (Configuración y Ejecución)

### Paso 1. Clonar el repositorio en tu equipo
```bash
git clone https://github.com/andrescA12/unipiloto-bigdata-u2.git
cd unipiloto-bigdata-u2
```

### Paso 2. Descargar el dataset crudo (sin subirlo a Git)
1. Descarga `online_retail_II.xlsx` desde UCI Machine Learning Repository (o `online_retail_II.csv` desde Kaggle: `mashlyn/online-retail-ii-uci`). La Celda 1 del notebook soporta **ambos formatos automáticamente**.
2. Guarda una copia local en `data/raw/` (Git la ignorará automáticamente gracias a `.gitignore`).

### Paso 3. Crear el esquema y el volumen en Databricks Free Edition
1. Inicia sesión en **Databricks Free Edition** y abre **SQL Editor** (o usa **Catalog** → `workspace`).
2. Ejecuta los siguientes comandos para crear el esquema y el volumen en Unity Catalog:
   ```sql
   CREATE SCHEMA IF NOT EXISTS workspace.retail_u2;
   CREATE VOLUME IF NOT EXISTS workspace.retail_u2.datos;
   ```
3. Ve al menú izquierdo **Catalog** → `workspace` → `retail_u2` → **Volumes** → `datos`.
4. Haz clic en **Upload to this volume** y sube `online_retail_II.xlsx` (o `online_retail_II.csv`).

### Paso 4. Conectar este repositorio como Git Folder en Databricks
1. En el menú izquierdo de Databricks, entra a **Workspace** → **Users** → `<tu_correo>`.
2. Haz clic en **Create** → **Git folder**.
3. Pega la URL HTTPS del repositorio: `https://github.com/andrescA12/unipiloto-bigdata-u2.git`, selecciona **GitHub** como proveedor y haz clic en **Create Git folder**.
4. Abre el notebook `notebooks/01_limpieza_online_retail_u2.ipynb`.
5. En la esquina superior derecha, asegúrate de seleccionar cómputo **Serverless** y haz clic en **Run all**.

### Paso 5. Tomar evidencias y descargar los CSV para Power BI Desktop
1. Durante la ejecución del notebook:
   - En la **Celda 2** y la **Celda 4**, captura los resultados de diagnóstico, `auditoria_calidad` y el **Data Profile nativo** del Antes y Después (`docs/capturas/`).
2. Ve en Databricks a **Catalog** → `workspace` → `retail_u2` → **Volumes** → `datos` → carpeta `exports/`.
3. Descarga los **5 archivos CSV** generados por la Celda 6 y guárdalos en tu carpeta local `data/exports/`:
   - `gold_fact_ventas.csv`
   - `gold_dim_productos.csv`
   - `gold_dim_clientes_rfm.csv`
   - `auditoria_calidad.csv`
   - `auditoria_distribucion.csv`
4. Abre **Power BI Desktop**, carga los 5 archivos CSV y sigue el paso a paso de relaciones, DAX y diseño en [docs/guia_powerbi_dax.md](docs/guia_powerbi_dax.md).

---

## 4. Entregables y Documentación del Proyecto
- **Informe Técnico Final (PDF):** [docs/Informe_Tecnico_U2_Equipo_BigData_14.pdf](docs/Informe_Tecnico_U2_Equipo_BigData_14.pdf)
- **Informe Técnico Editable (Word):** [docs/Informe_Tecnico_U2_Equipo_BigData_14.docx](docs/Informe_Tecnico_U2_Equipo_BigData_14.docx)
- **Pipeline PySpark (Databricks Serverless):** [notebooks/01_limpieza_online_retail_u2.ipynb](notebooks/01_limpieza_online_retail_u2.ipynb)
- **Tablero Interactivo Power BI (.pbix):** [powerbi/tablero_online_retail_u2.pbix](powerbi/tablero_online_retail_u2.pbix)
- **Guía de Power BI y DAX:** [docs/guia_powerbi_dax.md](docs/guia_powerbi_dax.md)

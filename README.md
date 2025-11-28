# 🇵🇪 Peruvian Public Spending ETL Pipeline (SIAF)

![Python](https://img.shields.io/badge/Python-3.10%2B-blue)
![SQL Server](https://img.shields.io/badge/MS%20SQL%20Server-2019%2B-red)
![Status](https://img.shields.io/badge/Status-Completed-success)

## 📋 Overview

This project implements a high-performance **ETL (Extract, Transform, Load) pipeline** to process and analyze massive public spending data from the Peruvian Ministry of Economy and Finance (MEF - Consulta Amigable).

The pipeline ingests over **100 Million records** (approx. 20GB of raw CSV data) covering the fiscal years **2021-2025**, transforming disparate datasets into a unified **Data Warehouse** in MS SQL Server, optimized for complex analytical queries.

## 🚀 Key Features & Engineering Decisions

* **Big Data Handling:** Implemented **Chunking strategies** (Pandas) to process files larger than available RAM (10GB+ CSVs) on a local machine.
* **Database Optimization:** Utilized **Clustered Columnstore Indexes** in SQL Server to reduce storage footprint by ~60% and improve aggregation query performance by 10x compared to traditional B-Tree indexes.
* **Robust Error Handling:** Developed a "bulletproof" loading script that handles:
    * Dynamic separator detection (`;` vs `,`).
    * Encoding mismatches (`Latin-1`).
    * Schema drifts (dynamic `VARCHAR(MAX)` mapping for variable text lengths).
* **Data Integrity:** Transactional loading with idempotent logic (safely allows re-runs for yearly updates).

## 🛠️ Tech Stack

* **Language:** Python 3.14
* **Libraries:** Pandas, SQLAlchemy, PyODBC
* **Database:** Microsoft SQL Server (Transact-SQL)
* **Concepts:** Data Warehousing, ETL, Batch Processing, Database Indexing.

## 📊 Architecture

1.  **Extract:** Read raw `.csv` files from local storage (sourced from MEF Data Portal).
2.  **Transform:**
    * Standardize column headers.
    * Handle encoding and delimiter inconsistencies across years.
    * Convert data types (Currency cleaning, Date parsing).
3.  **Load:** Bulk insert into SQL Server using `fast_executemany` for performance.
4.  **Optimize:** Data stored in a Columnstore-indexed Fact Table for rapid OLAP operations.

## 📸 Results Preview
![capture 1](img/cap1.jpg)

![capture 2](img/cap2.jpg)

## 💻 How to Run

### Prerequisites
* Python 3.8+
* MS SQL Server (Local or Cloud)
* ODBC Driver 17 for SQL Server

### Installation
1.  Clone the repo:
    ```bash
    git clone [https://github.com/bchaihuaque/siaf-etl-pipeline.git](https://github.com/bchaihuaque/siaf-etl-pipeline.git)
    ```
2.  Install dependencies:
    ```bash
    pip install -r requirements.txt
    ```

### Execution
1.  Run the SQL script `sql/01_create_tables.sql` to initialize the schema.
2.  Configure your database connection in `src/etl_pipeline.py`.
3.  Run the pipeline:
    ```bash
    python src/etl_pipeline.py
    ```

## 📈 Sample Analytics

The `sql/02_analysis_queries.sql` file contains queries answering key business questions, such as:
* Total Budget (PIA/PIM) vs. Execution (Devengado) per fiscal year.
* Top spending sectors and regions.
* Specific Budgetary Program performance (e.g., Health Emergencies).

---
**Author:** Bruno Chaihuaque
**Contact:** http://bchaihuaque.github.io bchaihuaque@pucp.pe bruno@stratesq.com
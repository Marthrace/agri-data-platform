# \# Ghana Agricultural Data Platform

# 

# A small, complete data engineering pipeline that collects, cleans, models and analyses Ghana commodity price and crop production data. It is a portfolio project built with free tools: Python, pandas, PostgreSQL and Power BI.

# 

# !\[Dashboard](docs/dashboard.png)

# 

# \*Dashboard built in Power BI (web) from a CSV export of `analytics.v\_prices`. Production data is modelled in the warehouse but not visualised.\*

# 

# \## What it does

# 

# 1\. \*\*Extracts\*\* two real datasets from CSV files: WFP market food prices for Ghana (via HDX) and FAOSTAT crop production.

# 2\. \*\*Loads\*\* them unchanged into a `raw` schema, stamped with source file and load time.

# 3\. \*\*Cleans and validates\*\* with pandas: typed columns, every price converted to GHS per kg, five quality checks, failed rows quarantined rather than dropped.

# 4\. \*\*Loads staging\*\* with upserts, incrementally, with a backfill option.

# 5\. \*\*Builds a star schema\*\* in an `analytics` schema, with a row-count reconciliation.

# 6\. \*\*Logs\*\* every run, with timings, row counts and failures.

# 

# \## Architecture

# 

# ```mermaid

# flowchart LR

# &#x20;   A\[WFP prices CSV] --> C\[read\_csv.py]

# &#x20;   B\[FAOSTAT CSV] --> C

# &#x20;   C --> D\[(raw schema)]

# &#x20;   D --> E\[Clean and validate]

# &#x20;   E --> F\[(staging schema)]

# &#x20;   E --> G\[quality\_log and rejected\_rows]

# &#x20;   F --> H\[(analytics star schema)]

# &#x20;   H --> I\[Power BI dashboard]

# ```

# 

# \## Scope

# 

# | Item | Choice |

# |---|---|

# | Geography | Ghana |

# | Commodities | Maize, Rice (local), Tomatoes (local) |

# | Prices | January 2020 to July 2023 (where the WFP file ends) |

# | Production | FAOSTAT, 2010 to 2024, annual |

# | Data origin | Both datasets are real. No simulated data is used. |

# 

# \## Results

# 

# | Stage | Rows |

# |---|---|

# | Raw WFP prices | 39,038 |

# | In scope (3 commodities, 2020 onward) | 3,335 |

# | Clean prices in staging and `fact\_price` | 3,334 |

# | Rejected (duplicate) | 1 |

# | Production rows (3 crops, 15 years) | 45 |

# | Dimensions | 1,461 dates, 3 commodities, 20 markets |

# 

# \## Engineering concepts demonstrated

# 

# | Concept | Where |

# |---|---|

# | ETL | `src/extract`, `src/transform`, `src/load` |

# | Idempotency | Raw load replaces a file's rows; staging and analytics use upserts on natural keys. Rerunning adds nothing. |

# | Incremental loading | Default run writes the last 31 days of prices; unchanged rows are detected and not rewritten |

# | Backfill | `--start` and `--end` reprocess any date range |

# | Data quality | Five checks in `clean\_prices.py`, four in `clean\_production.py`; results in `staging.quality\_log`, failed rows in `staging.rejected\_rows` |

# | Dimensional modelling | `fact\_price`, `fact\_production`, `dim\_date`, `dim\_commodity`, `dim\_market` |

# | Error handling | Retries with a pause, failures recorded in `staging.run\_log`, non-zero exit code |

# | Monitoring | `staging.run\_log` holds status, step timings and row counts per run |

# | Testing | 29 pytest unit tests covering parsing, unit conversion, every check, windowing and retries |

# | Version control | Committed after each working component |

# 

# \## Project structure

# 

# ```

# agri-data-platform/

# ├── data/raw/            original source files, never edited

# ├── docs/                error log, data source register, dashboard image

# ├── sql/                 01-05 create schemas and tables, 06 builds the star schema

# ├── src/

# │   ├── extract/         read\_csv.py

# │   ├── transform/       quality.py, clean\_prices.py, clean\_production.py, run\_cleaning.py

# │   ├── load/            load\_raw.py, load\_staging.py, upsert.py, build\_star.py

# │   ├── utils/           db.py (connection), db\_test.py

# │   └── run\_pipeline.py  one command for the whole pipeline

# ├── tests/               pytest unit tests

# ├── .env.example         template for database settings

# └── README.md

# ```

# 

# \## Data model

# 

# | Table | Grain |

# |---|---|

# | `analytics.fact\_price` | one row per commodity, market, date and price type |

# | `analytics.fact\_production` | one row per commodity per year |

# | `analytics.dim\_date` | one row per day, 2020 to 2023 |

# | `analytics.dim\_commodity` | maize, rice, tomatoes |

# | `analytics.dim\_market` | 20 WFP markets with region and coordinates |

# 

# `analytics.v\_prices` joins the price fact and its dimensions into one readable view.

# 

# \## How to run it

# 

# Requirements: Anaconda (or Miniconda) and PostgreSQL, both free, on Windows.

# 

# ```

# conda create -n agri python=3.11 pandas sqlalchemy psycopg2 pytest python-dotenv jupyter -y

# conda activate agri

# copy .env.example .env

# ```

# 

# Edit `.env` and put your PostgreSQL password in `DB\_PASSWORD`. Then create the database and tables:

# 

# ```

# psql -U postgres -h localhost -c "CREATE DATABASE agri\_platform;"

# for %f in (sql\\01\_create\_schemas.sql sql\\02\_create\_raw\_tables.sql sql\\03\_create\_quality\_tables.sql sql\\04\_create\_staging\_tables.sql sql\\05\_create\_analytics\_tables.sql) do psql -U postgres -h localhost -d agri\_platform -f %f

# ```

# 

# Run the pipeline and the tests from the project folder:

# 

# ```

# python -m src.run\_pipeline

# python -m pytest tests -q

# ```

# 

# Backfill a date range:

# 

# ```

# python -m src.run\_pipeline --start 2021-01-01 --end 2021-12-31

# ```

# 

# \## Data quality checks

# 

# | Dataset | Checks |

# |---|---|

# | WFP prices | required fields present; date, price, coordinates and unit readable; price per kg between 0 and 100 GHS; currency is GHS and market is inside Ghana; no duplicate date, market, commodity and price type |

# | FAOSTAT production | required fields present; year and value numeric; value not negative and unit matches the element; no repeated crop, element and year |

# 

# Rows outside the project scope are filtered on purpose and logged as `info`. Rows inside the scope that fail a check are stored with their full original data in `staging.rejected\_rows`.

# 

# \## Findings from the real data

# 

# \- \*\*Mixed pack sizes.\*\* Prices were quoted per `KG`, `50 KG`, `52 KG` or `100 KG`. All are converted to GHS per kg so they can be compared.

# \- \*\*A genuine duplicate.\*\* Kintampo, 15 March 2020, wholesale local rice, had two prices in different pack sizes. The rule keeps the measured (`actual`) one.

# \- \*\*Outdated regions.\*\* WFP uses Ghana's 10 former regions, not the current 16.

# \- \*\*A suspicious price.\*\* Tomato retail peaks at 69.04 GHS/kg against a typical value near 5. It passes the deliberately loose 100 GHS/kg ceiling and is flagged for review rather than removed.

# \- \*\*Tomato wholesale versus retail.\*\* The wholesale average per kg is far below retail, probably because of the crate unit. Worth investigating before drawing conclusions.

# 

# \## Limitations

# 

# \- WFP prices in this dataset end in July 2023.

# \- Dashboard averages are simple means of market-level observations, not volume-weighted.

# \- Eastern, Upper West and Western each contain only one market in this dataset, so their regional averages reflect a single market.

# \- Only `Tomatoes (local)` is used. The `navrongo` variant is excluded.

# \- The reconciliation check compares row counts between layers. It does not compare values.

# \- FAOSTAT quality flags (estimated, imputed) stay in the raw layer and are not carried into analytics.

# 

# \## Not included, and why

# 

# Airflow, dbt, Docker, cloud services and forecasting were left out to keep the project finishable in a week. Possible extensions:

# 

# \- an Airflow DAG calling `run\_pipeline.py`

# \- dbt models and tests replacing the SQL scripts

# \- value-level reconciliation between layers

# \- additional commodities and datasets

# \- price forecasting

# 

# \## Documentation

# 

# \- \[`docs/error\_log.md`](docs/error\_log.md): every error met while building, with cause, fix and prevention

# \- \[`docs/data\_sources.md`](docs/data\_sources.md): where each dataset came from

# 

# \## Data sources

# 

# \- World Food Programme, food prices for Ghana, via the Humanitarian Data Exchange (HDX)

# \- FAOSTAT, Crops and livestock products


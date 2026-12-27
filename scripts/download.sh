#!/bin/bash
# Downloads the monthly loan book of every supervised lender in Colombia (open data, CC BY-SA 4.0) and stores it as Parquet.
set -euo pipefail
cd "$(dirname "$0")/.."; mkdir -p data/raw
curl -fsS -G "https://www.datos.gov.co/resource/rvii-eis8.csv" --data-urlencode '$limit=500000' --data-urlencode '$order=:id' -o data/raw/loan_book.csv
python - <<'PY'
import duckdb
duckdb.sql("copy (from read_csv('data/raw/loan_book.csv')) to 'data/raw/loan_book.parquet' (format parquet, compression zstd)")
print(duckdb.sql("select count(*) as rows, min(fecha_corte)::date as first_month, max(fecha_corte)::date as last_month from 'data/raw/loan_book.parquet'"))
PY
rm data/raw/loan_book.csv

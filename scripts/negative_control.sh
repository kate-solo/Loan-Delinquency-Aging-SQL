#!/bin/bash
# Breaks the data on purpose, three times, and expects the named dbt test to FAIL each time.
set -uo pipefail
cd "$(dirname "$0")/.."; mkdir -p data/raw
export AGING_DB=broken.duckdb
bad=0
run_case() { # name, SQL that writes the damaged file, extra vars, test that must fail
    rm -f broken.duckdb* target/run_results.json
    python -c "import duckdb,sys; duckdb.sql(\"copy (\" + sys.argv[1] + \") to 'data/raw/broken.parquet' (format parquet)\")" "$2"
    # run the models first and the tests after them, so that one failed test does not hide another
    dbt seed --profiles-dir . >/dev/null 2>&1
    dbt run --profiles-dir . --vars "{loan_file: data/raw/broken.parquet$3}" >/dev/null 2>&1
    dbt test --profiles-dir . --vars "{loan_file: data/raw/broken.parquet$3}" >/dev/null 2>&1
    got=$(python -c "
import json
r=[x['status'] for x in json.load(open('target/run_results.json'))['results'] if '.$4' in x['unique_id']]
print(r[0] if r else 'not run')")
    if [ "$got" = "fail" ]; then echo "GOOD  $1: $4 = fail"; else echo "BAD   $1: $4 = $got"; bad=1; fi
}
src="from 'data/raw/loan_book.parquet'"
run_case "subtotal lines counted twice" "$src" ", keep_subtotals: true" matches_the_regulator
run_case "payroll and car labels swapped" "select * replace (case unicap when 4 then 5 when 5 then 4 else unicap end as unicap) $src" "" payroll_recovers_worse_every_year
run_case "one large lender missing" "$src where not (tipo_entidad = 1 and codigo_entidad = 7)" "" matches_the_regulator
rm -f broken.duckdb* data/raw/broken.parquet
exit $bad

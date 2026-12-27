"""Small extract for the automated tests: eight lenders, the last 30 months."""
import duckdb

duckdb.sql("""copy (from 'data/raw/loan_book.parquet'
    where tipo_entidad = 1 and codigo_entidad in (1, 7, 13, 23, 30, 39, 43, 49)
      and fecha_corte > (select max(fecha_corte) - interval 30 month from 'data/raw/loan_book.parquet')
    order by fecha_corte, codigo_entidad, unicap, renglon) to 'data/sample/loan_book.parquet' (format parquet, compression zstd)""")

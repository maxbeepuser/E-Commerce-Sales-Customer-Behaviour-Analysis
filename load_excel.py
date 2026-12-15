"""Optional, one-time Excel transfer. All business rules are in SQL."""
import hashlib
import sqlite3
import sys
import zipfile
from pathlib import Path
from urllib.request import urlretrieve
from openpyxl import load_workbook

root = Path(__file__).resolve().parent
path = root / 'rebuild.sqlite'
if path.exists():
    raise SystemExit('rebuild.sqlite exists. Move it before starting a new import.')
if len(sys.argv)>1:
    source = Path(sys.argv[1])
else:
    source = root / 'Online Retail.xlsx'
    if not source.exists():
        urlretrieve('https://archive.ics.uci.edu/static/public/352/online+retail.zip',root/'uci.zip')
        with zipfile.ZipFile(root/'uci.zip') as z:
            source.write_bytes(z.read('Online Retail.xlsx'))
digest = hashlib.sha256(source.read_bytes()).hexdigest()
print('Workbook SHA-256', digest)
wb = load_workbook(source, read_only=True, data_only=True)
rows = wb['Online Retail'].iter_rows(values_only=True)
if next(rows) != ('InvoiceNo','StockCode','Description','Quantity','InvoiceDate','UnitPrice','CustomerID','Country'):
    raise ValueError('Expected the eight original UCI columns')
def records():
    for inv,sku,desc,qty,ts,price,cid,country in rows:
        yield inv,sku,desc,qty,ts.isoformat(' ') if ts else None,price,cid,country
db = sqlite3.connect(path)
with db:
    db.executescript((root/'sql/01_source.sql').read_text(encoding='utf8'))
    db.executemany('INSERT INTO raw_retail VALUES (?,?,?,?,?,?,?,?)', records())
    print('Loaded rows',db.execute('SELECT COUNT(*) FROM raw_retail').fetchone()[0])
wb.close()
db.close()
print('Open rebuild.sqlite and execute sql/02_model.sql.')

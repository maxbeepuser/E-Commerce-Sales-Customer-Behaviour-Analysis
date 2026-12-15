"""Optional export utility. All metric logic lives in the SQL files."""
import csv, re, sqlite3, sys
from pathlib import Path
root = Path(__file__).resolve().parent
db = sqlite3.connect((root / (sys.argv[1] if len(sys.argv)>1 else 'retail.sqlite')).as_uri()+'?mode=ro',uri=True)
(root/'results').mkdir(exist_ok=True)
sql = (root/'sql/03_analysis.sql').read_text(encoding='utf8')
for key,query in re.findall(r'^-- Q(\d+ \| \w+)\n(.*?)(?=^-- Q\d+ \||\Z)',sql,re.M|re.S):
    name=key.replace(' | ','_')
    cur=db.execute(query)
    with (root/'results'/(name+'.csv')).open('w',encoding='utf8',newline='') as f:
        out=csv.writer(f)
        out.writerow([x[0] for x in cur.description])
        out.writerows(cur)
    print(name)
db.close()

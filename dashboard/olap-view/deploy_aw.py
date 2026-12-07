"""Copy the working, patched Northwind deployment, then install AW query files."""
from pathlib import Path
import json
import shutil
import tempfile

BASE = Path(__file__).resolve().parent
TOMCAT = Path(r'C:\xampp\tomcat')
SOURCE = TOMCAT / 'webapps' / 'olap-northwind'
TARGET = TOMCAT / 'webapps' / 'olap-adventureworks'


def main():
    if TARGET.exists() or TARGET.with_suffix('.war').exists():
        raise SystemExit('Target already exists. No files changed. Back it up outside webapps before retrying.')
    for rel in ('WEB-INF/web.xml', 'WEB-INF/lib/mondrian.jar', 'WEB-INF/lib/mysql-connector-j-8.0.33.jar', 'WEB-INF/classes/com/tonbeller/jpivot/mondrian/MondrianMemberTree.class'):
        if not (SOURCE / rel).is_file():
            raise SystemExit('Missing from working Northwind: ' + rel)
    q = json.loads((BASE / 'queries.json').read_text(encoding='utf-8'))
    k = json.loads((BASE / 'koneksi.json').read_text(encoding='utf-8'))
    if k['database'] != 'dwo_fakta' or k['user'] != 'aw_baca' or k['password'] == 'GANTI_DENGAN_PASSWORD_KAMU':
        raise SystemExit('Check koneksi.json first.')
    files = ['index.jsp','view.jsp','WEB-INF/nav.jspf','css/olap-view.css','WEB-INF/queries/schema.xml'] + ['WEB-INF/queries/' + item['id'] + '.jsp' for item in q['queries']]
    for rel in files:
        if not (BASE / rel).is_file():
            raise SystemExit('Missing: ' + rel + '. Run buat_query.py first.')
    for rel in files:
        if rel.startswith('WEB-INF/queries/') and rel.endswith('.jsp'):
            contents = (BASE / rel).read_text(encoding='utf-8')
            if '/dwo_fakta?' not in contents or 'user=aw_baca' not in contents or 'catalogUri="/WEB-INF/queries/schema.xml"' not in contents:
                raise SystemExit('Stale generated JSP: ' + rel + '. Run buat_query.py again.')
    print('Stop Tomcat in XAMPP. Northwind files will not be modified.')
    if input('Is Tomcat stopped? Type YES: ').strip().upper() != 'YES':
        raise SystemExit('Cancelled. No files changed.')
    def ignore(path, names):
        if Path(path) == SOURCE / 'WEB-INF':
            return [n for n in names if n in ('queries','nav.jspf')]
        if Path(path) == SOURCE:
            return [n for n in names if n in ('index.html','index-mondrian.html')]
        return []
    # Prepare outside webapps; only move into it after all copying succeeds.
    with tempfile.TemporaryDirectory(prefix='aw-deploy-', dir=TOMCAT) as tmp:
        stage = Path(tmp) / TARGET.name
        shutil.copytree(SOURCE, stage, ignore=ignore)
        for rel in files:
            dest = stage / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(BASE / rel, dest)
        if TARGET.exists() or TARGET.with_suffix('.war').exists():
            raise SystemExit('Target appeared during copy; cancelled.')
        stage.rename(TARGET)
    print('SUCCESS: AdventureWorks deployed to', TARGET)
    print('Start Tomcat: http://localhost:8080/olap-adventureworks/index.jsp')

if __name__ == '__main__':
    main()

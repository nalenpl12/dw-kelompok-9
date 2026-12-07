#!/usr/bin/env python3
"""
cek_query.py  |  Menjalankan SQL pembanding setiap query di queries.json ke MySQL,
lalu menulis hasil-yang-diharapkan.md. Bandingkan angkanya dengan tabel di OLAP view.

  python3 cek_query.py -u aw_baca -p          (meminta kata sandi)

Butuh klien mysql di PATH.
"""
import json, os, subprocess, sys, getpass, argparse
ap = argparse.ArgumentParser()
ap.add_argument('-u', '--user', default='aw_baca'); ap.add_argument('-p', '--password', action='store_true')
ap.add_argument('-H', '--host', default='127.0.0.1'); ap.add_argument('-d', '--database', default='dwo_fakta')
a = ap.parse_args()
env = dict(os.environ)
if a.password: env['MYSQL_PWD'] = getpass.getpass('Kata sandi MySQL: ')
DIR = os.path.dirname(os.path.abspath(__file__))
Q = json.load(open(os.path.join(DIR, 'queries.json'), encoding='utf-8'))
out = ['# Hasil yang diharapkan di OLAP view', '',
       'Dibuat oleh `cek_query.py` dari SQL pembanding di `queries.json`.',
       'Angka di tabel JPivot harus sama (format angka bisa berbeda). Ini tampilan awal, sebelum drill.', '']
hasil = {}
for q in Q['queries']:
    r = subprocess.run(['mysql', '-h', a.host, '-u', a.user, '--batch', '--default-character-set=utf8mb4', a.database, '-e', q['sql']],
                       capture_output=True, text=True, encoding='utf-8', env=env)
    if r.returncode:
        sys.exit(f"{q['id']}: {r.stderr.strip()}")
    rows = [line.split('\t') for line in r.stdout.strip().splitlines()]
    hasil[q['id']] = rows
    out += [f"## {q['judul']} (`view.jsp?query={q['id']}`)", '', '```', q['mdx'], '```', '',
            '| ' + ' | '.join(rows[0]) + ' |', '|' + '---|' * len(rows[0])]
    out += ['| ' + ' | '.join('' if c == 'NULL' else c for c in row) + ' |' for row in rows[1:]]
    out.append('')
open(os.path.join(DIR, 'hasil-yang-diharapkan.md'), 'w', encoding='utf-8').write('\n'.join(out))
json.dump(hasil, open(os.path.join(DIR, 'hasil-yang-diharapkan.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print(f"Selesai: {len(hasil)} query. Lihat hasil-yang-diharapkan.md")

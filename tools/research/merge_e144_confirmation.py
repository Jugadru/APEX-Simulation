"""Merge the two predeclared confirmation seed shards without changing any checks."""
import json,sys
from pathlib import Path
p=Path(sys.argv[1]); a=json.loads((p/'confirm_a.json').read_text()); b=json.loads((p/'confirm_b.json').read_text())
assert a['certs']==b['certs'] and a['stress']==b['stress'] and a['failures']==b['failures']==0
assert {r['seed'] for r in a['rows']}=={61001,62003}
assert {r['seed'] for r in b['rows']}=={63029,64007}
c={**a,'checks':a['checks']+b['checks'],'rows':a['rows']+b['rows'],'trace':a['trace']+b['trace'],'source_shards':['confirm_a.json','confirm_b.json'],'stress_deduplicated':True}
(p/'confirm.json').write_text(json.dumps(c,separators=(',',':')))

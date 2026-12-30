from pathlib import Path

path = Path('game/domain/systems/setup_system.gd')
text = path.read_text(encoding='utf-8-sig')
old = '''\t# Every race starts with six workers. The economy system assigns each one
\t# the race-specific worker visuals and the appropriate gathering job.
\tvar worker_count=6
'''
new = '''\t# Undead still use the human farmer placeholder for resource work. Their
\t# construction jobs are handled by underground channels and never consume a
\t# worker.
\tvar worker_count=6 if t.race in [0,2,3] else 0
'''
if old not in text:
    raise SystemExit('setup rollback anchor not found')
path.write_text(text.replace(old, new, 1), encoding='utf-8', newline='')

path = Path('game/domain/systems/economy_system.gd')
text = path.read_text(encoding='utf-8-sig')
old = '''\tif t.race not in [0,1,2,3]:return
'''
new = '''\tif t.race not in [0,2,3]:return
'''
if old not in text:
    raise SystemExit('economy rollback anchor not found')
path.write_text(text.replace(old, new, 1), encoding='utf-8', newline='')
print('restored existing population rules while keeping worker assets connected')

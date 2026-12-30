"""Sign and announce one immutable gameplay update. No process restart."""
from pathlib import Path
from release_checks import check_script,check_size,release_notes
import os,zipfile,sys,subprocess,json,hashlib
p=Path(__file__).resolve().parent
os.chdir(p)
rev=int(sys.argv[1])
u=p/'updates'
import msvcrt
# The signer has a shared input/output file. Keep competing builds separate.
build_guard=(u/'build.lock').open('a+b')
build_guard.seek(0)
msvcrt.locking(build_guard.fileno(),msvcrt.LK_LOCK,1)
assert 200<rev<300
if (u/'latest').exists() and int((u/'latest').read_text())>=rev:raise ValueError("Increase revision")
version=f'v0.2.{rev-200}'
if '--check' not in sys.argv:
 notes=release_notes(p,rev)
with zipfile.ZipFile(u/'content.zip','w',compression=zipfile.ZIP_DEFLATED) as z:
 z.writestr('rev.txt',str(rev))
 assets=p/'staging/woodland/out/dusk_assets' if '--woodland' in sys.argv else p/'game/dusk_assets'
 for asset in assets.glob('*.bin'):
  z.write(asset,'live%d/dusk_assets/%s'%(rev,asset.name))
 source=p/'staging/pair219/out' if '--pair219' in sys.argv else p/'staging/woodland/out' if '--woodland' in sys.argv else p/'staging/ink/out' if '--ink-hud' in sys.argv else p/'staging/crab212/out' if '--crab-hud' in sys.argv else p/'game'
 for f in source.iterdir():
  if f.suffix not in ('.gd','.gdshader') or f.name=='Start.gd':continue
  if '--crab-only' in sys.argv and (p/'staging/crab208/release'/f.name).exists():f=p/'staging/crab208/release'/f.name
  text=f.read_text(encoding='utf-8-sig')
  for name in ('AsunTalk.gd','BladeFlow.gd','Hunt.gd','Provisions.gd','Bamboo.gd','Field.gd','river.gdshader','PoolFight.gd','Crab.gd','Garden.gd','Hud.gd','Fox.gd','pond.gdshader','stream.gdshader','mist.gdshader','ridge.gdshader','dusk_assets/'):
   text=text.replace('res://'+name,'res://live%d/%s'%(rev,name))
  check_script(f.name,text)
  z.writestr('live%d/%s'%(rev,f.name),text)
subprocess.run([str(p/'tools/Godot_v4.6.1-stable_mono_win64_console.exe'),'--headless','--path','game','--script','../tools/sign.gd'],check=True,timeout=30)
pack=(u/'content.json').read_bytes()
check_size(pack)
import base64
assert base64.b64decode(json.loads(pack)['zip'])==(u/'content.zip').read_bytes()
assert (p/'tools/pub.txt').read_text().strip() in (p/'game/Start.gd').read_text(encoding='utf-8-sig')
if '--check' in sys.argv:
 print("preview",rev,len(pack))
 sys.exit(0)
with (u/'release.lock').open('a+b') as guard:
 guard.seek(0);msvcrt.locking(guard.fileno(),msvcrt.LK_LOCK,1)
 if any((u/name).exists() and int((u/name).read_text())>=rev for name in ('active','latest')):
  raise ValueError('Newer release already present')
 with (u/f'{rev}.json').open('xb') as f:f.write(pack)
 (u/'latest.tmp').write_text(str(rev))
 (u/'latest.tmp').replace(u/'latest')
print('published',rev,len(pack))
print(version+' 更新日志')
print(notes[version])





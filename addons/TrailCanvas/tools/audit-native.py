"""Pinned native Lua 5.1 audit host (lupa==2.6); no WoW client or user game control."""
import base64,hashlib,json,os,sys,time,zlib
from pathlib import Path
from lupa.lua51 import LuaRuntime
import lupa
ROOT=Path(__file__).resolve().parent.parent
os.chdir(ROOT)
vm=LuaRuntime(encoding=None,unpack_returned_tuples=True)
assert vm.eval(b'_VERSION')==b'Lua 5.1'
import ctypes
from ctypes import wintypes
class Counters(ctypes.Structure):
 _fields_=[('cb',wintypes.DWORD),('faults',wintypes.DWORD)]+[(n,ctypes.c_size_t)for n in ('peakRSS','rss','peakPaged','paged','peakNonpaged','nonpaged','pagefile','peakPagefile')]
def rss():
 c=Counters();c.cb=ctypes.sizeof(c)
 if ctypes.windll.psapi.GetProcessMemoryInfo(ctypes.c_void_p(-1),ctypes.byref(c),c.cb):return c.rss
 return None

count=0

def pack(v):
 if isinstance(v,str): return v.encode('utf8')
 if isinstance(v,dict): return vm.table_from({k.encode('utf8'):pack(x) for k,x in v.items()})
 if isinstance(v,list): return vm.table_from([pack(x) for x in v])
 return v

def unpack(v):
 if isinstance(v,bytes):return v.decode('utf8',errors='replace')
 if hasattr(v,'items'):return {str(unpack(k)):unpack(x) for k,x in v.items()}
 return v

def inflate(v,*_args):
 global count
 count+=1
 return zlib.decompress(v)

g=vm.globals();g[b'NativeDecode']=base64.b64decode;g[b'NativeInflate']=inflate
g[b'NativeClock']=lambda:time.perf_counter()*1000
def log(line):
 sys.stdout.write(line.decode('utf8',errors='replace')+'\n');sys.stdout.flush()
g[b'NativeLog']=log
vm.execute(b'''local log=NativeLog
print=function(...)local out={};for i=1,select('#',...)do out[i]=tostring(select(i,...))end;log(table.concat(out,'\\t'))end''')
scenario_output=os.getenv('AUDIT_SCENARIO_OUTPUT')
if scenario_output:
 def scenario(v):
  with open(scenario_output,'a',encoding='utf8')as f:f.write(json.dumps(unpack(v),ensure_ascii=False)+'\n')
 g[b'AuditScenario']=scenario
 vm.execute(b'local callback=AuditScenario;AuditScenario=function(...)return callback(...)end')
vm.execute(b'''table.unpack=table.unpack or unpack
for _,name in ipairs({'NativeDecode','NativeInflate','NativeClock'}) do
 local callback=_G[name];_G[name]=function(...)return callback(...)end
end''')
if sys.argv[1]=='--worker':
 zone=next(z for z in json.loads((ROOT/'tests/fixtures/audit-regions.json').read_text())['regions'] if z['id']==int(sys.argv[2]))
 output=Path(sys.argv[3]);runtime_sha=hashlib.sha256((ROOT/'addon/TrailCanvas/Core/Main.lua').read_bytes()).hexdigest()
 def record(v):
  row=unpack(v);row.update(inflateCalls=count,host='Lua 5.1 / lupa '+lupa.__version__,runtimeSha=runtime_sha,rss=rss())
  with output.open('a',encoding='utf8')as f:f.write(json.dumps(row,ensure_ascii=False)+'\n')
 g[b'NativeRecord']=record;g[b'AuditZone']=pack(zone)
 vm.execute((ROOT/'tests/audit-region.lua').read_bytes())
else:
 vm.execute(Path(sys.argv[1]).read_bytes())
 print(json.dumps({'host':'native Lua 5.1','lupa':lupa.__version__,'inflateCalls':count}))


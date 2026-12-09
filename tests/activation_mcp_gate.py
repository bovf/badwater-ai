"""Execute generated sole-owner MCP activation snippets, in synthetic HOME only."""
import hashlib,json,os,re,subprocess
from pathlib import Path
D=json.loads(Path('/harness/module-contexts.json').read_text())['cases'];P=json.loads(Path('/harness/paths.json').read_text());agent=Path(os.environ['HOME'])/'.pi/agent';agent.mkdir(parents=True);target=agent/'mcp.json';owner=agent/'badwater-mcp-owned.json';unchanged={}
for name in ['auth.json','settings.json','keybindings.json']:
 path=agent/name;path.write_bytes(('synthetic opaque '+name+'\n').encode());unchanged[name]=hashlib.sha256(path.read_bytes()).hexdigest()
raw=Path('/fixture/raw');raw.mkdir();data=Path('/fixture/derived');data.mkdir();(data/'user-project.fcproj').write_bytes(b'synthetic native user data');(data/'user-cache').mkdir();(data/'user-cache/keep').write_bytes(b'cache remains');private_files={str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in data.rglob('*') if p.is_file()}
original={'mcpServers':{'user-server':{'command':'/inert/server','env':{'opaque':'synthetic only'},'custom':[False,'é']}},'top':{'preserve':[1,False]}};target.write_text(json.dumps(original));
def run(case):
 expected_mode = target.stat().st_mode & 0o777 if target.is_file() and not target.is_symlink() else 0o644
 r=subprocess.run([P['bash']+'/bin/bash','-e','-c','source "$1"; eval "$2"','mcp-gate',D[case]['activationLibrary'],D[case]['mcp']],capture_output=True,text=True,timeout=20);assert r.returncode==0,(r.stdout,r.stderr);assert not r.stdout and not r.stderr,(r.stdout,r.stderr);assert not target.is_symlink() and target.stat().st_mode&0o777==expected_mode;assert owner.stat().st_mode&0o777==0o600
 assert {n:hashlib.sha256((agent/n).read_bytes()).hexdigest() for n in unchanged}==unchanged
 assert {str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in data.rglob('*') if p.is_file()}==private_files
 return json.loads(target.read_text())
# Simulate upgrading a previously managed home. Never infer ownership from a name alone.
retired={'badwater-video':{'command':'/old/video'}, 'context7':{'url':'https://example.invalid/mcp'}}
target.write_text(json.dumps({**original, 'mcpServers':{**original['mcpServers'], **retired}}));target.chmod(0o600)
owner.write_text(json.dumps({'version':1, 'servers':list(retired)}));owner.chmod(0o600)
a=run('preserveBuiltins');assert set(a['mcpServers'])=={'user-server','graphify','web-search','fixture'};assert a['mcpServers']['user-server']==original['mcpServers']['user-server'] and a['top']==original['top'];assert a['mcpServers']['graphify']['command'].startswith('/nix/store/')
b=run('onlyCraftMcp');assert set(b['mcpServers'])=={'user-server','craft-gridcraft'}
fig=run('figCraftMcp');assert set(fig['mcpServers'])=={'user-server','craft-figcraft'}
assert fig['mcpServers']['craft-figcraft']==D['figCraftMcp']['servers']['craft-figcraft']
cfg=json.loads(Path(fig['mcpServers']['craft-figcraft']['args'][0]).read_text())
assert cfg['application']=='figcraft' and cfg['command']==P['figcraft']+'/bin/figcraft-cli' and cfg['readRoots']==[]
c=run('onlyNew');assert set(c['mcpServers'])=={'user-server','fixture'}
assert run('piOff')==original;assert json.loads(owner.read_text())['servers']==[]
# An independently configured endpoint using a retired name is not ours to delete.
custom={**original, 'mcpServers':{**original['mcpServers'], 'context7':{'command':'/user/context7'}}}
target.write_text(json.dumps(custom));assert run('piOff')==custom
target.unlink();owner.unlink();decl=next(s for s in re.findall(r'/nix/store/[^\s\\]+',D['onlyNew']['mcp']) if s.endswith('-pi-mcp.json'));target.symlink_to(decl);assert set(run('onlyNew')['mcpServers'])=={'fixture'};assert not target.is_symlink();assert run('piOff')['mcpServers']=={}
Path('/fixture/acceptance.json').write_text(json.dumps({'soleOwnerTransitions':True,'ownedRetiredNamesRemoved':True,'unrelatedEntriesAndPrivateFilesPreserved':True,'storeSymlinkMigration':True}))
print('PASS generated MCP migration, including retiring only owned entries and preserving private data')

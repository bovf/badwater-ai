// Installed Pi: synthetic policy negatives plus optional real-producer empty-session stdio.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {pathToFileURL} from 'node:url';

assert.equal(process.env.BADWATER_CRAFT_ANYTHING_FIXTURE, '1');
assert.equal(process.env.PI_OFFLINE, '1');
const [core, matrixFile, skillFile, actualCli] = process.argv.slice(2);
const declaration = JSON.parse(fs.readFileSync(matrixFile, 'utf8')).enabled.servers['craft-anything'];
assert.equal(declaration.enabled, false);
assert.deepEqual(declaration.args, ['--clean-room', 'mcp']);
assert.deepEqual(declaration.env, {CRAFT_ANYTHING_MCP_ALL_TOOLS: '0'});
assert.equal(declaration.exposure, 'hidden');
const allowed = Object.keys(declaration.toolExposure).sort();
assert.equal(allowed.length, 8);
const root = `${core}/lib/pi/node_modules/@earendil-works/pi-coding-agent`;
const sdk = await import(pathToFileURL(`${root}/dist/index.js`));
const {builtInExtensions} = await import(pathToFileURL(`${root}/dist/extensions/index.js`));
const {emitSessionShutdownEvent} = await import(pathToFileURL(`${root}/dist/core/extensions/runner.js`));
const agentDir = path.join(process.env.HOME, '.pi/agent');
fs.mkdirSync(path.join(agentDir, 'skills/craft-anything'), {recursive: true, mode: 0o700});
fs.copyFileSync(skillFile, path.join(agentDir, 'skills/craft-anything/SKILL.md'));
const marker = path.join(process.cwd(), 'stdio-journal.jsonl');
const mock = path.join(process.cwd(), 'synthetic-mcp.mjs');
fs.writeFileSync(mock, `import fs from 'node:fs';import readline from 'node:readline';
const journal=process.env.FIXTURE_JOURNAL;
fs.appendFileSync(journal,JSON.stringify({event:'spawn'})+'\\n');
const names=JSON.parse(process.env.FIXTURE_TOOLS);
for await(const line of readline.createInterface({input:process.stdin})){
 if(!line.trim())continue;const m=JSON.parse(line);fs.appendFileSync(journal,JSON.stringify({event:m.method,tool:m.params?.name})+'\\n');
 if(m.id===undefined)continue;let result;
 if(m.method==='initialize')result={protocolVersion:m.params.protocolVersion,capabilities:{tools:{}},serverInfo:{name:'synthetic-craft-anything',version:'1'}};
 else if(m.method==='tools/list')result={tools:names.map(name=>({name,description:'Synthetic policy fixture',annotations:{readOnlyHint:true},inputSchema:{type:'object',properties:{}}}))};
 else if(m.method==='tools/call')result={content:[{type:'text',text:'synthetic-session'}]};
 else {console.log(JSON.stringify({jsonrpc:'2.0',id:m.id,error:{code:-32601,message:'unsupported fixture method'}}));continue;}
 console.log(JSON.stringify({jsonrpc:'2.0',id:m.id,result}));
}
`);
const rejected = ['rebuild_start', 'setup_apply', 'future_unknown_tool'];
const errors = [];
for (const mode of ['disabled', 'synthetic', ...(actualCli ? ['real'] : [])]) {
  const enabled = mode !== 'disabled';
  const server = mode === 'real' ? {...declaration, command: actualCli, enabled: true} : {...declaration, command: process.execPath, args: [mock], enabled,
    env: {...declaration.env, FIXTURE_JOURNAL: marker, FIXTURE_TOOLS: JSON.stringify([...allowed, ...rejected])}};
  const config = {mcpServers: {'craft-anything': server}};
  fs.writeFileSync(path.join(agentDir, 'mcp.json'), JSON.stringify(config), {mode: 0o600});
  fs.writeFileSync(path.join(agentDir, 'settings.json'), JSON.stringify({defaultTools: ['+codemode'], enableInstallTelemetry: false, enableAnalytics: false}), {mode: 0o600});
  fs.writeFileSync(path.join(agentDir, 'auth.json'), 'opaque-synthetic-auth\n', {mode: 0o600});
  const before = Object.fromEntries(['mcp.json', 'settings.json', 'auth.json'].map(file => [file, fs.readFileSync(path.join(agentDir, file))]));
  const settingsManager = sdk.SettingsManager.create(process.cwd(), agentDir);
  const loader = new sdk.DefaultResourceLoader({cwd: process.cwd(), agentDir, settingsManager, noContextFiles: true,
    extensionFactories: builtInExtensions.filter(e => ['mcp', 'codemode', 'tool-search'].includes(e.name))});
  await loader.reload();
  const loaded = loader.getExtensions();
  assert.deepEqual(loaded.errors, []); assert.deepEqual(loaded.warnings, []); assert.deepEqual(loader.getSkills().diagnostics, []);
  assert.equal(loaded.extensions.filter(e => e.commands.has('mcp')).length, 1);
  const skills = loader.getSkills().skills.filter(s => s.name === 'craft-anything');
  assert.equal(skills.length, 1); assert.equal(skills[0].disableModelInvocation, true);
  const modelRuntime = await sdk.ModelRuntime.create({authPath: path.join(agentDir, 'inert-auth.json'), modelsPath: null, refreshOnCreate: false, allowModelNetwork: false});
  const {session} = await sdk.createAgentSession({cwd: process.cwd(), agentDir, settingsManager, resourceLoader: loader, sessionManager: sdk.SessionManager.inMemory(process.cwd()), modelRuntime,
    model: {id: 'inert', name: 'Inert', provider: 'fixture', api: 'openai-completions', baseUrl: 'http://127.0.0.1:1', reasoning: false, input: ['text'], cost: {input: 0, output: 0, cacheRead: 0, cacheWrite: 0}, contextWindow: 8192, maxTokens: 1}});
  try {
    await session.bindExtensions({mode: 'print', onError: error => errors.push(error)});
    const mcp = loaded.extensions.find(e => e.path === 'builtin:mcp'); assert(mcp);
    const ctx = {cwd: process.cwd(), hasUI: false, mode: 'print', ui: {notify() {}}};
    await mcp.commands.get('mcp').handler('', ctx);
    const qualify = name => `mcp__craft_anything__${name}`;
    if (!enabled) {assert(!fs.existsSync(marker), 'disabled server spawned'); assert(!session.getCallableToolNames().includes(qualify('core_session_show')));}
    else {
      for (const name of allowed) assert(session.getCallableToolNames().includes(qualify(name)), name);
      for (const name of rejected) {
        const tool = qualify(name); assert(!session.getCallableToolNames().includes(tool));
        session.setActiveToolsByName([...session.getActiveToolNames(), tool]); assert(!session.getActiveToolNames().includes(tool));
      }
      const reply = await mcp.tools.get(qualify('core_session_show')).definition.execute('fixture-read', {}, undefined, undefined, ctx);
      assert(!reply.isError);
      if (mode === 'real') {
        const state = JSON.parse(reply.content.find(block => block.type === 'text').text).result;
        assert.equal(state.clean_room, true); assert.equal(state.open, false); assert.equal(state.project, null);
        assert.deepEqual(state.targets, []); assert.equal(state.server.name, 'craft-anything');
      } else assert.equal(reply.content[0].text, 'synthetic-session');
    }
    for (const [file, bytes] of Object.entries(before)) assert(fs.readFileSync(path.join(agentDir, file)).equals(bytes), file);
    assert.equal(fs.statSync(path.join(agentDir, 'mcp.json')).mode & 0o777, 0o600);
  } finally {
    await emitSessionShutdownEvent(session.extensionRunner, {type: 'session_shutdown', reason: 'quit'});
    await session.dispose();
  }
}
const journal = fs.readFileSync(marker, 'utf8').trim().split('\n').map(JSON.parse);
assert.equal(journal.filter(e => e.event === 'spawn').length, 1);
assert.deepEqual(journal.filter(e => e.event === 'tools/call').map(e => e.tool), ['core_session_show']);
assert.deepEqual(errors, []);
console.log('PASS installed Pi/skill + synthetic stdio: disabled zero-spawn, explicit fixture enable exposes 8 exact reads, hides mutations/unknowns despite hints; sole MCP owner/private state preserved; no model/account/live target calls');
if (actualCli) console.log('PASS actual producer Craft Anything CLI/Pi stdio end-to-end: 8 reviewed reads, forced Clean room, empty target/project, no provider/setup/capture/rebuild');

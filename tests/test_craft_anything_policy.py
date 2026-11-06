"""Check evaluated policy only; real installed CLI/MCP tests are separate."""
import json
import sys
from pathlib import Path

READS = {
    'list_toolsets', 'core_session_show', 'core_targets_list', 'core_unknowns_show',
    'core_evidence_show', 'core_evidence_browse', 'core_investigation_show', 'core_journal_read',
}
NEGATIVES = {
    'piOff': 'requires badwater.ai.pi.enable',
    'missingPackage': 'exact producer craft-anything package',
    'excludedApplication': 'explicit disablement is respected',
    'excludedMaster': 'explicit disablement is respected',
    'excludeCodemode': 'Codemode MCP exposure requires',
    'namespaceCollision': 'unique after builtin',
}
assert sys.argv[1:], 'Provide at least one evaluated policy matrix'
for file in map(Path, sys.argv[1:]):
    matrix = json.loads(file.read_text())
    assert len(matrix) == 12
    for name, fragment in NEGATIVES.items():
        assert any(fragment in error for error in matrix[name]['failed']), (file, name)
    assert {name for name, case in matrix.items() if case.get('failed')} == NEGATIVES.keys()
    for name in ['defaultOff', 'baseline', 'disabledPoison']:
        case = matrix[name]
        assert not case['enabled'] and not case['selected'] and not case['skills'] and not case['servers'], (file, name)
    for name in ['enabled', 'explicitConnect', 'preserved']:
        case = matrix[name]
        assert case['enabled'] and case['selected']
        server = case['servers']['craft-anything']
        assert server['enabled'] == (name == 'explicitConnect')
        assert server['command'].endswith('/bin/craft-anything-cli')
        assert server['args'] == ['--clean-room', 'mcp']
        assert server['env'] == {'CRAFT_ANYTHING_MCP_ALL_TOOLS': '0'}
        assert server['exposure'] == 'hidden' and server['toolExposure'] == {key: 'codemode' for key in READS}
        assert set(case['skills']) == {'.pi/agent/skills/craft-anything/SKILL.md'}
        assert 'badwaterPiMcp' in case['activationNames']
        assert not any('craftanything' in action.lower() for action in case['activationNames'])
    saved = matrix['preserved']
    assert saved['preferences'] == {'defaultProvider': 'anthropic', 'defaultModel': 'existing-model', 'extraSettings': {'compaction': {'keepRecentTokens': 9876}}}
    assert saved['servers']['existing']['command'] == '/fixture/existing'
    print(f'PASS {file.name}: 12 Craft Anything cases/default-off/disabled transport/exact reads/ownership/preference guards')

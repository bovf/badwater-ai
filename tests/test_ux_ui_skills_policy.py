"""Check caller-evaluated UX/UI opt-in matrices; no activation or runtime operation."""
import json
import sys
from pathlib import Path

for file in sys.argv[1:]:
    matrix = json.loads(Path(file).read_text())
    system = matrix.pop("system")
    linux = system.endswith("-linux")
    for name in ["defaultOff", "baseline", "disabledPoison", "explicitDisabled"]:
        case = matrix[name]
        assert not case["failed"], (system, name, case)
        assert not case["enabled"]
        assert not any(p["name"] == "ux-ui-agent-skills" for p in case["selected"])
        assert not any("ux-ui-cli" in p for p in case["packages"])
    baseline = matrix["baseline"]
    for name in ["enabled", "duplicate"]:
        case = matrix[name]
        if not linux:
            assert case["failed"] and any("Linux" in error for error in case["failed"])
            continue
        assert not case["failed"], (system, name, case)
        assert case["enabled"]
        assert len([p for p in case["selected"] if p["name"] == "ux-ui-agent-skills"]) == 1
        assert len([p for p in case["packages"] if "ux-ui-cli" in p]) == 1
        assert case["servers"] == baseline["servers"], "skills must not configure MCP"
        assert case["activationNames"] == baseline["activationNames"], "no new activation writer"
        assert set(case["fileNames"]) - set(baseline["fileNames"]) == {".pi/agent/nix-packages/ux-ui-agent-skills"}
    for name in ["missingPackage", "missingMetadata", "badCount", "badType", "piOff"]:
        assert matrix[name]["failed"], (system, name)
    print(f"PASS {system}: eleven policy cases; lazy/default-off and prerequisites; one deduplicated package/helper, no hooks/MCP/writer")

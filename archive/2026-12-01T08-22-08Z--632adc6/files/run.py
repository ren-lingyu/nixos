import json
import subprocess
from pathlib import Path
import sys

root = Path(__file__).resolve().parent
expressions = root / "experiments.nix"
loader = Path(sys.argv[3])
cases = sys.argv[4:] or """A_callable A_builtinArgs A_missing B_overlays C_native C_unknown C_type C_false C_forceFalse C_missingSide C_lazySide C_dependency C_unselected C_resourceIsNotModule D_bind D_noncanonical D_low D_unreserved D_duplicate D_relative E_topology""".split()
results = {}
for case in cases:
    args = f'f: f {{ project = {sys.argv[1]}; nixpkgs = {sys.argv[2]}; loader = {loader}; caseName = "{case}"; }}'
    cmd = ["timeout", "120s", "nix", "eval", "--offline", "--no-write-lock-file", "--json", "--file", str(expressions), "--apply", args]
    result = subprocess.run(cmd, text=True, capture_output=True)
    row = {"exit": result.returncode}
    if result.returncode == 0:
        row["value"] = json.loads(result.stdout)
    if result.stderr:
        row["diagnostic"] = result.stderr
    results[case] = row
    print(case, row.get("value", result.stderr.strip().splitlines()[-1] if result.stderr else result.returncode))
(root / "observations.json").write_text(json.dumps(results, indent=2) + "\n")

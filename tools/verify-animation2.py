"""Check Seduce's global-node migration against the original tracked motion.

Run from any directory: python tools/verify-animation2.py
This checks content, not game playback or actor eligibility.
"""
import copy
import json
import subprocess
from pathlib import Path

root = Path(__file__).resolve().parents[1]
baseline = "e90e057:OSF/Seduce/OSFSeduce.osf.json"
old = json.loads(subprocess.check_output(["git", "show", baseline], cwd=root))
motion = json.loads((root / "OSF/Seduce/OSFSeduce.osf.json").read_text())
sidecar = json.loads((root / "OSF/Intimacy/seduce/seduce.intimacy.json").read_text())
assert motion["schema"] == 2
nodes = {node["id"]: node for node in motion["nodes"]}
assert len(nodes) == len(motion["nodes"]) == 12
expected = {}
for scene in old["scenes"]:
    addresses = {n["id"]: scene["id"] if n["id"] == scene["entry"]
                 else scene["id"] + "/" + n["id"] for n in scene["nodes"]}
    for child in scene["nodes"]:
        node = {k: copy.deepcopy(v) for k, v in scene.items()
                if k not in ("id", "entry", "linearStages", "nodes", "tags")}
        node.update(copy.deepcopy(child))
        node["id"] = addresses[child["id"]]
        node["roles"] = copy.deepcopy(scene.get("roles", old["roles"]))
        node["tags"] = list(dict.fromkeys(old.get("tags", []) + scene.get("tags", []) + child.get("tags", [])))
        if child["id"] == scene["entry"]:
            node["tags"].append("seduce.entry")
        node.pop("allowManualHold", None)
        for edge in node.get("edges", []):
            if edge["to"] != "$end":
                edge["to"] = addresses[edge["to"]]
        expected[node["id"]] = node
landmark_ids = ("intimacy.vaginal-entrance", "intimacy.erect-tip")
assert set(motion["contactLandmarks"]) == {*landmark_ids, "intimacy.erect-base"}
for marker in motion["contactLandmarks"].values():
    assert marker["bone"] == "C_Hips" and len(marker["offset"]) == 3
for node_id, node in expected.items():
    if node_id.split("/")[0] in ("osf_seduce_bridge", "osf_seduce_downdog"):
        for stage in node["stages"]:
            stage["contactAlignment"] = {
                "reference": {"role": 0, "landmark": landmark_ids[0]},
                "moving": {"role": 1, "landmark": landmark_ids[1]},
                "target": "clips", "window": [0, 1], "maxDistance": 0,
            }
            if "/" in node_id:
                stage["contactAlignment"]["maxDistance"] = 0.24
                stage["contactAlignment"]["movingAxisBase"] = "intimacy.erect-base"
                stage["contactAlignment"]["movingSupportBones"] = ["L_Calf", "R_Calf", "L_Toe", "R_Toe"]
assert nodes == expected, "Migration changed authored timing, clips, cues, roles or routes"
assert {n["id"] for n in motion["nodes"] if "seduce.entry" in n["tags"]} == {
    s["id"] for s in old["scenes"]}
assert len(sidecar["nodes"]) == 8 and sidecar["revision"] == 5
assert {node_id for node_id, semantic in sidecar["nodes"].items() if semantic.get("playerCutEntry") is True} == {
    "osf_seduce_bridge", "osf_seduce_downdog"}
for node_id, semantic in sidecar["nodes"].items():
    assert "motion" not in semantic  # the key is the motion node
    node = nodes[node_id]
    assert set(semantic["roles"]) == {r["name"] for r in node["roles"]}
    assert semantic["entryPose"] == semantic["exitPose"]
for node in motion["nodes"]:
    for stage in node["stages"]:
        for clip in stage["clips"]:
            assert (root / clip).is_file(), clip
print("PASS: 12 nodes, 3 preserved entry IDs, 8 semantic bindings; authored playback data preserved.")

"""Hide the two Eagle position choices in OSFSeduce.esm until Eagle is described for OSF Intimacy.

Eagle's motion nodes have no Intimacy sidecar, so every Eagle start is refused. This adds a global
and makes both "[Eagle] ..." player choices require it, so the choice is not offered while it is 0.
Set the global to 1 (or change its default here) once Eagle has sidecars and body alignment.

  GLOB 001173 SeduceEagleEnabled   0
  INFO 001003 "[Eagle] Lay on your back and put your legs against my chest."   (player on top)
  INFO 00100C "[Eagle] I want you deep inside while I put my legs against you."  (player on bottom)

Safe to run twice. Usage: python tools/esm/Hide-EagleChoice.py [--input ...] [--output ...]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from spriggit_edit import QUEST, replace_once, run, write

GLOBAL = """FormKey: 001173:OSFSeduce.esm
EditorID: SeduceEagleEnabled
FormVersion: 582
Data: 0
"""

CONDITION = """Conditions:
- MutagenObjectType: ConditionFloat
  Data:
    MutagenObjectType: GetGlobalValueConditionData
    FirstParameter: 001173:OSFSeduce.esm
  ComparisonValue: 1
StartScenePhase: ''
"""

CHOICES = [
    ("001002_OSFSeduce.esm", "001003_OSFSeduce.esm.yaml", "'[Eagle] Lay on your back and put your legs against my chest.'"),
    ("00100B_OSFSeduce.esm", "00100C_OSFSeduce.esm.yaml", "'[Eagle] I want you deep inside while I put my legs against you.'"),
]
MARKER = os.path.join("Globals", "SeduceEagleEnabled - 001173_OSFSeduce.esm.yaml")


def edit(tree):
    write(os.path.join(tree, MARKER), GLOBAL)
    for topic, info, line in CHOICES:
        path = os.path.join(tree, QUEST, "DialogTopics", topic, "Responses", info)
        with open(path, encoding="utf-8") as handle:
            if line not in handle.read():
                raise SystemExit(f"{info} is not the expected Eagle choice")
        replace_once(path, "StartScenePhase: ''\n", CONDITION)


if __name__ == "__main__":
    run(__doc__.splitlines()[0], MARKER, edit)

"""Add the Seduce invite perk to OSFSeduce.esm through Spriggit (see PARTNER_PREFERENCES.md, slice 2).

Serializes the plugin to YAML in a temporary folder, adds or edits the records below, and writes a new
plugin. Safe to run twice: a plugin that already has the perk is left alone.

  GLOB 001170 SeduceInvited           0; 1 only while the manager starts the greeting scene
  GLOB 001171 SeduceWillingAffinity   300; COM_Affinity a partner needs before the choice is offered
  PERK 001172 SeduceInvitePerk        adds the "Seduce" activation choice on willing partners
  SCEN 000823 greeting scene          pheromone condition becomes (pheromone OR SeduceInvited == 1)
  QUST 000819 manager script          four new properties

Usage:
  python tools/esm/Add-InvitePerk.py [--input OSFSeduce.esm] [--output OSFSeduce.esm]
      [--spriggit <Spriggit.CLI.exe>] [--data <Starfield Data folder>]
"""
import argparse, os, shutil, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PACKAGE_VERSION = "0.40.1"
COM_AFFINITY = 0x000A1B80  # Starfield.esm actor value; conditions store it as a raw form ID

GLOBAL_INVITED = """FormKey: 001170:OSFSeduce.esm
EditorID: SeduceInvited
FormVersion: 582
Data: 0
"""

GLOBAL_WILLING = """FormKey: 001171:OSFSeduce.esm
EditorID: SeduceWillingAffinity
FormVersion: 582
Data: 300
"""

PERK = f"""FormKey: 001172:OSFSeduce.esm
EditorID: SeduceInvitePerk
FormVersion: 582
VirtualMachineAdapter:
  ScriptFragments:
    ExtraBindDataVersion: 3
    Script:
      Name: Fragments:Perks:PRKF_SeduceInvitePerk_01001172
      Properties:
      - MutagenObjectType: ScriptObjectProperty
        Name: OSFSeduceMgr
        Object: 000819:OSFSeduce.esm
    Fragments:
    - Unknown2: 1
      ScriptName: Fragments:Perks:PRKF_SeduceInvitePerk_01001172
      FragmentName: Fragment_Entry_00
Description:
  TargetLanguage: English
Flags:
- PcPlayable
Ranks:
- Effects:
  - MutagenObjectType: PerkEntryPointAddActivateChoice
    Conditions:
    - Conditions:
      - MutagenObjectType: ConditionFloat
        Data:
          MutagenObjectType: IsInCombatConditionData
    - RunOnTabIndex: 1
      Conditions:
      - MutagenObjectType: ConditionFloat
        Data:
          MutagenObjectType: GetIsPlayableRaceConditionData
        ComparisonValue: 1
      - MutagenObjectType: ConditionFloat
        Data:
          MutagenObjectType: IsChildConditionData
      - MutagenObjectType: ConditionFloat
        Data:
          MutagenObjectType: GetDeadConditionData
      - MutagenObjectType: ConditionFloat
        Data:
          MutagenObjectType: IsInCombatConditionData
      - MutagenObjectType: ConditionFloat
        Data:
          MutagenObjectType: IsInSceneConditionData
      - MutagenObjectType: ConditionGlobal
        CompareOperator: GreaterThanOrEqualTo
        Data:
          MutagenObjectType: GetValueConditionData
          FirstParameter: {COM_AFFINITY}
        ComparisonValue: 001171:OSFSeduce.esm
    PerkEntryID: 0
    ButtonLabel:
      TargetLanguage: English
      Value: Seduce
    Flags: []
    EntryPoint: Activate
    PerkConditionTabCount: 2
  Description:
    TargetLanguage: English
  UnknownStatic: 000002:Starfield.esm
"""

SCENE_OLD = """Conditions:
- MutagenObjectType: ConditionFloat
  CompareOperator: GreaterThan
  Data:
    MutagenObjectType: HasMagicEffectConditionData
    RunOnType: Reference
    Reference: 000014:Starfield.esm
    FirstParameter: 00081A:OSFSeduce.esm
"""

SCENE_NEW = """Conditions:
- MutagenObjectType: ConditionFloat
  CompareOperator: GreaterThan
  Flags:
  - OR
  Data:
    MutagenObjectType: HasMagicEffectConditionData
    RunOnType: Reference
    Reference: 000014:Starfield.esm
    FirstParameter: 00081A:OSFSeduce.esm
- MutagenObjectType: ConditionFloat
  Data:
    MutagenObjectType: GetGlobalValueConditionData
    FirstParameter: 001170:OSFSeduce.esm
  ComparisonValue: 1
"""

QUEST_OLD = """    - MutagenObjectType: ScriptObjectProperty
      Name: SeduceLoopScale
      Object: 00112E:OSFSeduce.esm
"""

QUEST_NEW = """    - MutagenObjectType: ScriptObjectProperty
      Name: SeduceGreetScene
      Object: 000823:OSFSeduce.esm
    - MutagenObjectType: ScriptObjectProperty
      Name: SeduceInvitePerk
      Object: 001172:OSFSeduce.esm
    - MutagenObjectType: ScriptObjectProperty
      Name: SeduceInvited
      Object: 001170:OSFSeduce.esm
    - MutagenObjectType: ScriptObjectProperty
      Name: SeduceLoopScale
      Object: 00112E:OSFSeduce.esm
"""

QUEST_TAIL_OLD = """    - MutagenObjectType: ScriptObjectProperty
      Name: SeduceStripMode
      Object: 00112D:OSFSeduce.esm
"""

QUEST_TAIL_NEW = QUEST_TAIL_OLD + """    - MutagenObjectType: ScriptObjectProperty
      Name: SeduceWillingAffinity
      Object: 001171:OSFSeduce.esm
"""


def spriggit(exe, *args):
    result = subprocess.run([exe, *args], capture_output=True, text=True)
    if result.returncode != 0:
        sys.exit("Spriggit failed:\n" + result.stdout[-3000:] + result.stderr[-3000:])


def replace_once(path, old, new):
    with open(path, encoding="utf-8", newline="") as handle:
        text = handle.read()
    crlf = "\r\n" in text
    text = text.replace("\r\n", "\n")
    if text.count(old) != 1:
        sys.exit(f"{os.path.basename(path)}: expected exactly one match for the block starting {old.splitlines()[1]!r}")
    text = text.replace(old, new)
    with open(path, "w", encoding="utf-8", newline="") as handle:
        handle.write(text.replace("\n", "\r\n") if crlf else text)


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--input", default=os.path.join(ROOT, "OSFSeduce.esm"))
    parser.add_argument("--output", default=os.path.join(ROOT, "OSFSeduce.esm"))
    parser.add_argument("--spriggit", default=os.path.join(os.path.dirname(ROOT), "Tools", "Spriggit", "Spriggit.CLI.exe"))
    parser.add_argument("--data", default=r"C:\Program Files (x86)\Steam\steamapps\common\Starfield\Data")
    args = parser.parse_args()

    work = tempfile.mkdtemp(prefix="osfseduce-esm-")
    try:
        tree = os.path.join(work, "yaml")
        spriggit(args.spriggit, "serialize", "--InputPath", args.input, "--OutputPath", tree, "--GameRelease", "Starfield",
                 "--PackageName", "Spriggit.Yaml", "--PackageVersion", PACKAGE_VERSION, "--DataFolder", args.data)
        perk = os.path.join(tree, "Perks", "SeduceInvitePerk - 001172_OSFSeduce.esm.yaml")
        if os.path.exists(perk):
            print("The invite perk is already present; nothing to do.")
            return
        quest = os.path.join(tree, "Quests", "SeduceMainQuest - 000819_OSFSeduce.esm")
        write(os.path.join(tree, "Globals", "SeduceInvited - 001170_OSFSeduce.esm.yaml"), GLOBAL_INVITED)
        write(os.path.join(tree, "Globals", "SeduceWillingAffinity - 001171_OSFSeduce.esm.yaml"), GLOBAL_WILLING)
        write(perk, PERK)
        replace_once(os.path.join(quest, "Scenes", "SeduceMainQuest_Scene01_Greet - 000823_OSFSeduce.esm.yaml"), SCENE_OLD, SCENE_NEW)
        replace_once(os.path.join(quest, "RecordData.yaml"), QUEST_OLD, QUEST_NEW)
        replace_once(os.path.join(quest, "RecordData.yaml"), QUEST_TAIL_OLD, QUEST_TAIL_NEW)
        built = os.path.join(work, "OSFSeduce.esm")
        spriggit(args.spriggit, "deserialize", "--InputPath", tree, "--OutputPath", built, "--DataFolder", args.data)
        shutil.copyfile(built, args.output)
        print(f"Wrote {args.output}")
    finally:
        shutil.rmtree(work, ignore_errors=True)


if __name__ == "__main__":
    main()

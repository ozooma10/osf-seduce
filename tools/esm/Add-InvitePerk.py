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
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from spriggit_edit import QUEST, replace_once, run, write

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


MARKER = os.path.join("Perks", "SeduceInvitePerk - 001172_OSFSeduce.esm.yaml")


def edit(tree):
    quest = os.path.join(tree, QUEST)
    write(os.path.join(tree, "Globals", "SeduceInvited - 001170_OSFSeduce.esm.yaml"), GLOBAL_INVITED)
    write(os.path.join(tree, "Globals", "SeduceWillingAffinity - 001171_OSFSeduce.esm.yaml"), GLOBAL_WILLING)
    write(os.path.join(tree, MARKER), PERK)
    replace_once(os.path.join(quest, "Scenes", "SeduceMainQuest_Scene01_Greet - 000823_OSFSeduce.esm.yaml"), SCENE_OLD, SCENE_NEW)
    replace_once(os.path.join(quest, "RecordData.yaml"), QUEST_OLD, QUEST_NEW)
    replace_once(os.path.join(quest, "RecordData.yaml"), QUEST_TAIL_OLD, QUEST_TAIL_NEW)


if __name__ == "__main__":
    run(__doc__.splitlines()[0], MARKER, edit)

"""Add the installed activity picker to the player-top and player-bottom dialogue scenes."""
from pathlib import Path

from spriggit_edit import QUEST, replace_once, run, write


TOPICS = Path(QUEST) / "DialogTopics"
MARKER = TOPICS / "001174_OSFSeduce.esm" / "RecordData.yaml"

TOPIC = """FormKey: {topic}:OSFSeduce.esm
FormVersion: 582
Quest: 000819:OSFSeduce.esm
Category: Scene
Subtype: CustomScene
SubtypeName: CustomScene
TopicInfoList:
- {info}:OSFSeduce.esm
"""

CHOICE = """FormKey: {info}:OSFSeduce.esm
FormVersion: 582
Flags: {{}}
Responses:
- Emotion: 0C866C:Starfield.esm
  EmotionOut: -1
  ResponseText:
    TargetLanguage: English
    Value: Choose from installed activities
  ScriptNotes: ''
  Edits: ''
  AlternateLipText: ''
StartScenePhase: ''
SubtitlePriority: Low
"""


def add_topic(topics, topic, info, response):
    target = topics / f"{topic}_OSFSeduce.esm"
    write(target / "RecordData.yaml", TOPIC.format(topic=topic, info=info))
    write(target / "Responses" / f"{info}_OSFSeduce.esm.yaml", response)


def edit(tree):
    topics = Path(tree) / TOPICS
    # Reuse the existing generic spoken reply and attach the role-specific end fragment.
    reply = (topics / "00083A_OSFSeduce.esm" / "Responses" / "00083B_OSFSeduce.esm.yaml").read_text(encoding="utf-8")
    scenes = Path(tree) / QUEST / "Scenes"
    for scene, previous_reply, choice, choice_info, answer, answer_info in (
        ("SeduceMainQuest_Scene02_PlayerTop - 00082A", "001008", "001174", "001175", "001176", "001177"),
        ("SeduceMainQuest_Scene03_PlayerBottom - 000837", "001011", "001178", "001179", "00117A", "00117B"),
    ):
        add_topic(topics, choice, choice_info, CHOICE.format(info=choice_info))
        add_topic(topics, answer, answer_info, reply.replace("00083B", answer_info))
        after = f"    NpcResponse: {previous_reply}:OSFSeduce.esm\n"
        pair = f"  - PlayerChoice: {choice}:OSFSeduce.esm\n    NpcResponse: {answer}:OSFSeduce.esm\n"
        replace_once(scenes / f"{scene}_OSFSeduce.esm.yaml", after, after + pair)


if __name__ == "__main__":
    run(__doc__, MARKER, edit)

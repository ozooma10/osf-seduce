# Partner preferences

Status: **design, 2026-12-02. Slice 1 (§4) and the Settings half of slice 2 (§5) are implemented;
nothing has run in game.** Willingness and slice 3 need ESM records and are not started.

The port played a scene and paid a flat affinity reward per partner climax. This redesign makes
the scene something the player does: each partner has preferences, the player reads them from
how the partner responds, and the reward depends on how well they read them. Over repeated
encounters the player learns each partner.

It builds on four OSF Intimacy additions ([CALLER_INTERACTION_PROPOSAL](../OSF%20Intimacy/docs/CALLER_INTERACTION_PROPOSAL.md)):
the control event, per-participant meter modifiers, the encounter summary and the owner channel.
Intimacy supplies the mechanisms; every rule below is Seduce's.

## 1. The loop

1. **Before.** The player starts a Bridge or Down Dog encounter from dialogue, as today.
2. **During.** The partner has a preferred speed and a preferred position. While the player
   matches them the partner's excitement climbs faster; while the player misses both it crawls.
   The partner says so, as one-line prompts: "Slower…", "Turn me around", "Just like that". The
   player responds with the controls they already have: speed, switching position, Finish.
3. **During, optional.** Two actions: *Ask what they like* reveals one preference, once per
   encounter. *Hold back* slows the player's own excitement so they can finish together.
4. **After.** Affinity scales with the result instead of a flat amount per climax. Doing well
   reveals what the player had been guessing, and that knowledge is kept for that partner.

Auto mode is the opt-out. While the encounter is in Auto, Seduce removes its modifiers and stays
quiet, and the reward falls back to the old flat amount. Players who don't want a minigame lose
nothing they had before.

## 2. Preferences

Each partner has two, derived from their form ID so they are stable across saves without any
setup, and stored once met:

| Preference | Values | Read from |
|---|---|---|
| Speed | slow (below 0.85×), steady, fast (1.25× and above) | `EncounterEvent.Speed`, reported by `EVENT_CONTROL` |
| Position | `bridge` or `down_dog` | `EncounterEvent.EntryPose` of the committed node |

Content from other packs with other pose names counts as neither matched nor missed for position,
and the partner never asks about it.

Steady is the default playback speed, so a third of partners are happy with the start speed and
the rest ask to change it. Position is a coin flip, so about half want a switch. Both are
deliberately easy for the first slice; finer preferences wait for content that can express them.

## 3. Rules

**Excitement.** Seduce sets one modifier, source `osfseduce`, on the partner only:

| Matched | Partner fill |
|---|---|
| speed and position | ×1.6 |
| one of them | ×1.0 |
| neither | ×0.5 |
| paused, Auto, or not yet evaluated | no modifier |

**Prompts.** Evaluated on Intimacy events (begin, stage, change, control, and excitement
crossings), never on a timer. A missed preference produces a hint, at most one every 8 seconds,
shown for 6. Once a preference is known, its hint also names it: "Slower… (they like it slow)".
Crossing 50 and 75 while both match produces a positive line.

| Situation | Prompt | Tone |
|---|---|---|
| Too fast | "Slower…" | negative |
| Too slow | "Faster." | negative |
| Wrong position, wants `down_dog` | "Turn me around." | negative |
| Wrong position, wants `bridge` | "I want to see you." | negative |
| Both match, excitement rising | "Just like that." / "Don't stop." | positive |

**Actions.**

| Id | Label | Effect |
|---|---|---|
| `ask` | Ask what they like | Reveals the next unknown preference as a prompt and records it as known. Disabled after use for the rest of the encounter. |
| `hold` | Hold back / Let go | Toggles a modifier of ×0.3 on the player's own meter. |

**Reward**, once, at the end of an interactive encounter that was not interrupted:

```
score = 0.4 + 0.6 × (partner climaxed)
      + 0.5 × (player and partner climaxed within 10 s of each other)
      + 0.5 × (fraction of active, non-Auto time with both preferences matched)
affinity += SeduceAffinityIncreaseGlobal × score       (0.4× to 2.0× the old per-climax amount)
anger    -= SeduceAngerLevelDecreaseGlobal × score
```

The existing enable switches and amounts on the companion terminal still apply. A matched
fraction of 0.6 or more reveals every preference for that partner. A notification summarizes
the result in one line: *Deeply satisfied*, *Satisfied*, *Distracted* or *Unsatisfied*.

Encounters that are not interactive (Random, Eagle, console helpers, no OSF UI) keep the old
behaviour: the flat reward per partner climax.

## 4. Slice 1: Papyrus only (implemented)

Everything above, in `OSFSeduceManager.psc`, with no new ESM records:

- Partner records are script arrays on the manager quest, saved with it: up to 128 partners,
  each with speed, position, known flags and an encounter count.
- The manager registers for begin, stage, change, climax, end, excitement, control and action
  events on Seduce's own encounters.
- Time with both preferences matched is accumulated between events with
  `Utility.GetCurrentRealTime`, only while unpaused and not in Auto. It is an approximation that
  includes game-pause time between events.
- Papyrus has no actor-name function, so prompts are lines of speech without a speaker name.
  The UI shows who is in the scene.

## 5. Slice 2

### Settings page (implemented)

The terminal switch became an OSF Settings page instead, so it needs no ESM records:
`SFSE/Plugins/OSF/Settings/schemas/osf.seduce.json`, mod ID `osf.seduce`.

| Control | Effect |
|---|---|
| **Partner preferences** (on) | Off: no modifiers, prompts or actions, and the original flat reward per partner climax. Turning it off mid-encounter stops the loop at once; the actions stay visible until the encounter ends. |
| **Forget learned preferences** | Clears what the player has learned about every partner. Their preferences stay the same. |

The manager registers for changes and the action on init and after every load. Without OSF
Settings the loop stays on. Seduce's build now imports `OSF Settings\data\Scripts\Source` and
deploys the `SFSE` folder.

### Willingness (not started)

The ESM round-trips through Spriggit 0.40.1 (`Tools/Spriggit`, with `--DataFolder` pointing at
the game's `Data`). Every record and subrecord survives unchanged except the header's record
count and next-ID counter, and the order of script properties, which are looked up by name.

The pheromone gate is the greeting scene `SeduceMainQuest_Scene01_Greet` (000823). Its
conditions require the player to have `SeduceChem_Effect_SeductionPheromones` and the speaker to
be an adult of a playable race, and no dialogue topic starts it. It most likely starts when the
player activates an actor who meets those conditions (its flags 0x2000 and 0x4000 have no
names in Mutagen). Adding "or the speaker's affinity is high enough" to those conditions would
therefore replace every conversation with a high-affinity companion, quests included.

The non-pheromone way in has to be a separate player dialogue option offered only to a willing
partner: affinity at or above a threshold, not in combat, and not within a cooldown after an
*Unsatisfied* encounter. Its response reuses an existing voiced line, and it starts the existing
top/bottom choice. This ESM has no player-initiated topic to copy, so the record shape needs a
working example and an in-game check before it ships.

## 6. Slice 3 (not started)

**Afterglow.** A short buff after a *Satisfied* or better result, and one comment line from the
companion. Spoken lines need voice assets; this uses existing vanilla lines or text only, never
generated imitations of the companions' voice actors.

## 7. Not verified

Compiles only. Untested in game: whether the Settings page loads and its switch and action
reach the manager, whether prompts and actions appear (that depends on the OSF
Intimacy UI work, which publishes them), how often the partner talks in practice, whether the
×0.5/×1.6 split feels fair, and whether event-driven time accounting is close enough.

# Partner preferences

Status: **design, 2026-12-02. Slices 1 (§4) and 2 (§5) are implemented; nothing has run in game,
and the invite in §5 needs an in-game check before it can be trusted.** Slice 3 is not started.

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
   matches them the partner's excitement bar gains on the player's own; with one missed it falls
   behind; with both missed it barely moves. The partner says so, as one-line prompts:
   "Slower…", "Turn me around", "Just like that". The player responds with the controls they
   already have: speed, switching position, Finish.
3. **The finish is the test.** The result depends on how full the partner's bar is at the moment
   the finish begins. In Manual the player chooses that moment. In Auto the scene finishes as
   soon as either bar is full, so a player who is ahead of their partner finishes alone.
4. **During, optional.** Two actions: *Ask what they like* reveals one preference, once per
   encounter. *Hold back* slows the player's own bar so the partner can catch up.
5. **After.** Affinity scales with the result instead of a flat amount per climax. Matching the
   partner for most of the encounter reveals what the player had been guessing, and that
   knowledge is kept for that partner.

The loop runs in Manual and Auto alike. Turning off *Use partner preferences* on the
Settings page (§5) restores the flat reward starting with the next encounter.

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
| speed and position | ×1.3 |
| one of them | ×0.7 |
| neither | ×0.25 |
| paused, loop switched off, or the finish has begun | no modifier |

The player's own bar fills at ×1.0, so these rates say whether the partner is gaining or falling
behind. At ×0.25 a bar needs about six minutes at medium intensity, so waiting alone does not
get a partner there.

**Prompts.** Evaluated on every Intimacy event (stage, change, control, excitement crossings)
and on a five-second timer that runs from the start of the encounter until its finish begins.
The partner stays quiet during the introduction and the finishing clip; outside Seduce's own
clips they always talk. Each prompt shows for six seconds.

- **A fix is confirmed at once.** When a preference that was missed at the previous evaluation
  is matched now, the partner says a positive line straight away (at most one every 2 seconds).
- **A miss is repeated** at most every 10 seconds while it lasts. Speed is asked for first, then
  position. Once a preference is known, its hint also names it: "Slower… (they like it slow)".
- **Praise** comes when both match and the partner's bar crosses 50 or 75 on the way up.

Position lines depend on whether the partner holds the `top` role, read at the start and after
each activity change.

| Situation | Partner below | Partner on top | Tone |
|---|---|---|---|
| Too fast | "Slower…" | "Slower…" | negative |
| Too slow | "Faster." | "Faster." | negative |
| Wrong position, wants `down_dog` | "Turn me around." | "Turn around for me." | negative |
| Wrong position, wants `bridge` | "I want to see you." | "Lie back. I want to see you." | negative |
| A missed preference was just fixed, or both match and the bar is rising | "Yes... better." / "Don't stop." / "Mm, that's it." / "Just like that.", in rotation | same | positive |

**Actions.**

| Id | Label | Effect |
|---|---|---|
| `ask` | Ask what they like | Reveals the next unknown preference as a prompt and records it as known. Disabled after use for the rest of the encounter. |
| `hold` | Hold back / Let go | Toggles a modifier of ×0.3 on the player's own meter. |

**Reward**, once, at the end of an interactive encounter that reached its finish:

```
P = the partner's bar when the finish began, 0 to 100
score = 0.3 + 1.2 × P / 100
      + 0.5 when both bars were at 85 or more ("together")
affinity += SeduceAffinityIncreaseGlobal × score × preferenceAffinityPercent / 100
anger    -= SeduceAngerLevelDecreaseGlobal × score
```

| Partner's bar at the finish | Result | Affinity at 25 points and 100% |
|---|---|---|
| under 50 | Left wanting; they decline the Seduce choice for a game day | 7.5 to 22 |
| 50 to 84 | Content, but wasn't there yet | 22.5 to 33 |
| 85 or more | Satisfied | 33 to 37.5 |
| 85 or more, and the player's bar too | Deeply satisfied, finished together | 45.5 to 50 |

85 is the level at which OSF Intimacy's strip marks a bar as close. The finish begins when the
scene enters one of Seduce's finishing clips (`…/climax`); the bars are read at that event,
before the climax cues reset them. Content from another pack is judged on the bars as of the last
event before its first climax, which can be up to 25 points stale.

An encounter that is stopped or interrupted before its finish pays nothing. The existing enable
switches and amounts on the companion terminal still apply. Matching both preferences for 60% of
at least 20 seconds reveals every preference for that partner.

The earlier version of this rule scored whether the partner climaxed and whether both climaxed
within ten seconds. Seduce's finishing clips fire both climax cues a fraction of a second apart,
so both were true every time a scene finished, and the bars decided nothing.

Encounters without partner preferences give a flat reward per partner climax.
The affinity gain is `SeduceAffinityIncreaseGlobal × flatAffinityPercent / 100`.

## 4. Slice 1: Papyrus only (implemented)

Everything above, in `OSFSeduceManager.psc`, with no new ESM records:

- Partner records are script arrays on the manager quest, saved with it: up to 128 partners,
  each with speed, position, known flags and an encounter count.
- The manager registers for begin, stage, change, climax, end, excitement, control and action
  events on Seduce's own encounters.
- Time with both preferences matched is accumulated between events with
  `Utility.GetCurrentRealTime`, only while unpaused and before the finish. It is an approximation
  that includes game-pause time between events, and it is used only for learning preferences.
- Papyrus has no actor-name function, so prompts are lines of speech without a speaker name.
  The UI shows who is in the scene.

## 5. Slice 2

### Settings page (implemented)

The terminal switch became an OSF Settings page instead, so it needs no ESM records:
`SFSE/Plugins/OSF/Settings/schemas/osf.seduce.json`, mod ID `osf.seduce`.

| Control | Effect |
|---|---|
| **Use partner preferences** (on) | At the start of each interactive encounter, this enables preference hints, actions and a reward based on the partner's excitement at the finish. With it off, each partner climax gives a fixed reward. Changes during an encounter apply to the next one. |
| **Forget learned preferences** | Clears learned speeds and positions for every partner in the current save. Partners keep their preferences and any wait before their next invitation. |
| **With partner preferences (%)** (100) | Multiplies the affinity earned from the encounter result. |
| **Per climax without preferences (%)** (100) | Multiplies the flat affinity gain for each partner climax. This also applies to non-interactive encounters. |

Both affinity sliders range from 0% to 400% and apply when a reward is paid. At 0% that
mode awards no affinity. Anger relief follows its own terminal settings and the encounter score.

The manager registers for changes and the action on init and after every load. Without OSF
Settings the loop stays on. Seduce's build now imports `OSF Settings\data\Scripts\Source` and
deploys the `SFSE` folder.

### Asking a willing partner (implemented, not run in game)

Starfield has no way to add a line to someone else's conversation: dialogue choices live inside
scenes, and nothing merges choices from other mods the way Skyrim's top-level topics did. What
it does have is the *add activate choice* perk entry, which vanilla uses for things like the
Trackers Alliance bounty tag. Seduce uses the same mechanism.

**For the player:** looking at a willing partner shows a second choice, **Seduce**, beside Talk.
Choosing it starts the same greeting the pheromone starts, with the same top or bottom and
position choices. The pheromone stays as the shortcut that works on anyone.

**Willing** means, as conditions on the perk so the choice is simply absent otherwise:

- a living adult of a playable race, not in combat and not already in a scene;
- the player is not in combat;
- `COM_Affinity` at or above `SeduceWillingAffinity`, default 300. Vanilla companion story steps
  unlock at 100, 200, 300 and so on up to 800. Non-companions have no affinity, so they never
  qualify unless the threshold is set to 0.

Two more checks run in Papyrus when the choice is taken: neither is already in an encounter, and
the partner is not within the day-long cooldown that follows a *Left wanting* result, in which
case a notification says they are not in the mood.

Under **Invitations**, *Show Seduce beside Talk* (on) enables the extra choice.
*Affinity needed to invite* (300, range 0 to 1000) sets its threshold.

**Records**, added by [tools/esm/Add-InvitePerk.py](tools/esm/Add-InvitePerk.py) through Spriggit:

| Record | Change |
|---|---|
| GLOB `SeduceInvited` 001170 | New, 0. Raised to 1 only while the manager starts the scene. |
| GLOB `SeduceWillingAffinity` 001171 | New, 300. Set from the Settings page on load. |
| PERK `SeduceInvitePerk` 001172 | New. One *add activate choice* entry labelled Seduce with the conditions above, and a fragment calling `OSFSeduceManager.Invite`. |
| SCEN `SeduceMainQuest_Scene01_Greet` 000823 | The pheromone condition becomes pheromone **or** `SeduceInvited == 1`. |
| QUST `SeduceMainQuest` 000819 | Four new properties on the manager script. |

The script serializes the plugin to YAML, edits it and rebuilds it, and does nothing if the perk
is already there. Spriggit 0.40.1 needs `--DataFolder` pointing at the game's `Data`. Rebuilding
this plugin unchanged alters only the header's record count and next-ID counter and the order of
script properties, which are looked up by name; the built perk has the same subrecords as the
vanilla bounty perk.

`Invite` forces `SeduceSpeakerAlias` to the partner, raises `SeduceInvited`, calls
`SeduceGreetScene.Start()` and lowers the flag a second later. It also lowers it on load.

**To check in game, in this order:**

1. The Seduce choice appears on a companion above the threshold and not on anyone else.
2. Choosing it starts the greeting scene with that partner, and the scene's choices lead to an
   encounter as they do with the pheromone.
3. Whether `Scene.Start()` needs the `SeduceInvited` condition at all. If the scene starts without
   it, the condition and the one-second window can go.
4. The alias left forced to the last partner has no side effects between invites.
5. An existing save picks up the manager's new properties and the perk.

## 6. Slice 3 (not started)

**Afterglow.** A short buff after a *Satisfied* or better result, and one comment line from the
companion. Spoken lines need voice assets; this uses existing vanilla lines or text only, never
generated imitations of the companions' voice actors.

## 7. Not verified

Compiles only. Untested in game:

- the invite checks listed in §5;
- whether the Settings page loads and its switches and action reach the manager;
- whether prompts and actions appear on OSF Intimacy's strip;
- how often the partner talks in practice;
- whether the 1.3 / 0.7 / 0.25 rates make finishing together achievable but not automatic;
- how Auto's own walk to the finishing clip moves the bars before they are read;
- whether event-driven time accounting is close enough for learning preferences.

# OSF Seduce

OSF Seduce is a Starfield port of the **SAF/NAF Seduce** mod by **Gray User**, rebuilt to run on the OSF Animation framework.

The mod requires:

- OSF Animation 2.0 candidate (https://github.com/ozooma10/osf-animation).
- Matching OSF Intimacy built for scene API 3.0/services API 5.0. Seduce starts its scenes as OSF Intimacy
  encounters and rewards companions on their climax events.

## Build

```powershell
.\Build.ps1
```

See `BUILD.md` for compile-only, deploy-only, and custom target examples. The introduction
act annotations remain provisional; see [offline compatibility](OFFLINE_COMPATIBILITY.md)
for the exact visual review gaps and current Eagle limitation.

The Animation 2.0 migration uses global motion nodes and `EncounterRequest.NodeId`.
The three original scene IDs remain the entry node IDs; interior nodes append
`/build`, `/intense`, or `/climax`. Tag-based starts require `seduce.entry`, so
they do not start midway through a sequence. Intimacy owns manual progression;
the retired `allowManualHold` motion field is removed. Rebuild and install Seduce
and Intimacy together, including their PEX, content, and UI/settings files.

Run `python tools/verify-animation2.py` to verify the preserved entry IDs, authored
timing/cues/routes, and semantic bindings. Bridge/Down Dog retain their existing
Haters fit and anatomy/access requirements; configure those actors/providers in
Intimacy before testing. Offline checks do not qualify saved VM migration or live
playback. The old `Stage` debug helper controls a node's internal segments, not
global-node jumps; use Intimacy navigation for the migrated sequence.

## Partner preferences

Bridge and Down Dog started from dialogue are interactive encounters, and they run the partner
preference loop described in [PARTNER_PREFERENCES.md](PARTNER_PREFERENCES.md). Each partner
prefers a speed and a position. The partner gives hints in Intimacy's encounter UI, and you can
respond by changing speed or switching positions. Matching their preferences makes their
excitement bar gain on yours. If you play for at least 20 seconds before the finish and match both
preferences for at least 60% of that time, Seduce remembers them for that partner.

The partner's excitement when the finish begins determines the affinity reward. In Manual you
choose when to finish. In Auto the scene finishes when either bar fills. Seduce pays the reward
once at the end. An encounter stopped before its finish pays nothing. Encounters without partner
preferences give a flat reward per partner climax.

A companion who likes the player enough shows a **Seduce** choice beside Talk, which starts the
same greeting as the Seduction Pheromone. The pheromone still works on anyone.

When a start is refused, a notification says why, using OSF Intimacy's player-facing hint: for
example that a body or access isn't set up in Intimacy's People page, or that someone involved
is in combat. An encounter that OSF Intimacy interrupts also says why.

In **OSF Settings → OSF Seduce**, **Invitations** controls whether Seduce appears beside Talk
and how much affinity it takes. Under **During encounters**, you can turn partner
preferences on or off for your next encounter, or forget what you've learned about all partners
in the current save.

Under **Affinity gain**, set the reward separately for encounters with partner preferences and
for each partner climax without preferences. Both sliders run from 0% to 400% of the reward
set on the companion terminal. For example, with the usual 25 points per climax, 50% gives
12.5 points and 200% gives 50. Set either slider to 0% to turn off affinity gain for that mode.

## In-Game Smoke Test

Enable this mod and OSF Animation in MO2, launch through SFSE, then use the console:

```text
cgf "OSFSeduce.Random" <refA> <refB>
cgf "OSFSeduce.Bridge" <refA> <refB>
cgf "OSFSeduce.Stop" <refA>
cgf "OSFSeduce.Reload"
```

`Random` and the pose helpers select by tags among enabled sidecar-backed content. Matching
tags alone do not opt a node into Intimacy. Caller-provided `Acts` and `ExcludeActs` are retained
by the helpers and remain hard encounter constraints. A refused start reports its reason in
`<Documents>\My Games\Starfield\SFSE\Logs\OSF Intimacy.log`.

## Credits

- **Gray User** - original NAF Seduce mod, animations, and sounds.
- This project is a port of NAF Seduce to the OSF framework for Starfield.

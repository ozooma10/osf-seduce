# OSF Seduce

OSF Seduce is a Starfield port of the **SAF/NAF Seduce** mod by **Gray User**, rebuilt to run on the OSF Animation framework.

The mod requires:

- OSF Animation 2.0 candidate (https://github.com/ozooma10/osf-animation).
- A matching OSF Intimacy build. Seduce starts its scenes through Intimacy, which handles
  actor preparation, activity selection and encounter controls.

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

Bridge and Down Dog support a vanilla male top and female partner with their stock
bodies and underwear. Both positions use their original paired clips. If the top
uses the supported Haters body and extended male skeleton, Intimacy can equip the
erect presentation and Animation can align it to the receiving body. Leave **Body**
on **Automatic** and **Vaginal access** on **Auto** for the first test. Seduce uses the receiving
actor's vaginal anatomy as its default for access. An explicit **Off** choice
or a blocking device can still prevent the encounter.

Run `python tools/verify-animation2.py` to check the entry IDs, timing, cues, routes
and semantic bindings. Use Intimacy's move picker to switch positions. The
`Stage` debug helper controls the current node's internal segments.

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

Enable OSF Seduce, its `OSFSeduce.esm`, OSF Animation and OSF Intimacy in MO2.
Include OSF Settings and OSF UI for the encounter controls. Launch through SFSE.
At a Pharmaceutical Lab, craft **Seduction Pheromone** from one Hippolyta and
one Hallucinogen. For a console test, run `help "Seduction Pheromone" 4 ALCH`,
then `player.additem <displayed FormID> 1`. Use it from Aid and talk to an
eligible adult within two minutes. Alternatively, a companion with at least
300 affinity offers **Seduce** beside Talk under default invitation settings.

Choose the player's role. **Bridge** and **Down Dog** start the named position
immediately. **Choose from installed activities** opens a list for this pair and
their surroundings. Selecting an entry starts the pack's authored sequence.
Furniture activities appear when a matching site is nearby. Closing the picker
returns to gameplay. Try both player roles, since a pack can require a specific
cast or anatomy. For a direct playback check, use these console commands.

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

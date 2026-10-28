# OSF Seduce

OSF Seduce is a Starfield port of the **SAF/NAF Seduce** mod by **Gray User**, rebuilt to run on the OSF Animation framework.

The mod requires:

- OSF Animation (https://github.com/ozooma10/osf-animation)
- OSF Intimacy, the adult encounter layer over OSF Animation. Seduce starts its scenes as OSF Intimacy
  encounters and rewards companions on their climax events.

## Build

```powershell
.\Build.ps1
```

See `BUILD.md` for compile-only, deploy-only, and custom target examples. The introduction
act annotations remain provisional; see [offline compatibility](OFFLINE_COMPATIBILITY.md)
for the exact visual review gaps and current Eagle limitation.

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

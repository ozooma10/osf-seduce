# Build and Deploy

Run from this folder:

```powershell
.\Build.ps1
```

That compiles `OSFSeduce.psc`, `OSFSeduceManager.psc`, and the fragment sources, then deploys the bridge mod payload to the sibling MO2 folder:

```text
..\MO2\mods\OSF Seduce
```

The build imports OSF Settings' Papyrus sources from the sibling `OSF Settings` checkout.

Useful variants:

```powershell
.\Build.ps1 -NoDeploy
.\Build.ps1 -NoCompile
.\Build.ps1 -Target "C:\Path\To\MO2\mods\OSF Seduce"
```

Deployment copies:

- `OSFSeduce.esm`
- `meta.ini`
- `Scripts`
- `OSF`
- `SFSE` (OSF Settings panel schema)
- `Sound`

It overwrites matching files but does not mirror-delete unrelated files from the target mod folder.

## Offline compatibility after Intimacy request changes

Rebuild every Seduce caller and fragment using the current sibling framework sources. Run
from the source folder so the Papyrus compiler cannot scan generated directories elsewhere:

```powershell
Push-Location Scripts/Source
try { & ../../Build.ps1 -NoDeploy } finally { Pop-Location }
```

This writes compiled PEX files under `Scripts/` and does not deploy. `NewRequest` preserves
caller-supplied `Acts` and `ExcludeActs`; defaults remain empty. Callers requiring `Acts = "vaginal"`
will reject the provisional body-contact intros because inclusion checks the entry act set.

From the **OSF Intimacy** repository, validate the actual Seduce payload with the production loader:

```powershell
xmake build -P test/content -j 2 content-validate
python tools/Verify-SeduceConversion.py "../OSF Seduce" --runtime-validator build/content-tests/content-validate.exe
```

The Python check covers identities, entry declarations, existing assets, beats and conversion
invariants. The native executable resolves all converted nodes and segments using the same
semantic code as the plugin. Neither validates visual contact, alignment or audio; see
[offline compatibility and review flags](OFFLINE_COMPATIBILITY.md). Eagle still lacks sidecars.

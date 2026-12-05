# Offline Intimacy compatibility — 2026-10-27

This source pass targets Intimacy's node-identity contract (`cc81eef`) and Acts/ExcludeActs
contract (`72d4b7b`). It does not qualify an installed build pair. Nothing was deployed or run
in game during this pass.

## Source changes

- All eight sidecar keys are the global motion node IDs, with case-insensitive
  lookup and duplicate detection. The separate `motion` binding is retired.
- Sidecar revision 3 adds direct `body` + `body` contact, top to bottom, at `slow` pace to
  `osf_seduce_bridge/intro` and `osf_seduce_downdog/intro`. All other declarations and the
  Intimacy-owned equipment policy are preserved.
- `OSFSeduce.NewRequest` forwards caller `Acts` and `ExcludeActs`, alongside the existing
  strip and length options. Pose helpers retain their existing tags and navigation policy.
- The conversion checker rejects missing entry acts, old semantic aliases, case-only
  duplicate claims and invalid segment addresses. Optional native validation uses Intimacy's
  production parser, resolver and runtime destination reader.

## Provisional semantics requiring visual review

The intro contact declarations follow the SDK example. They are **authoring assumptions**,
not observations of the animation clips. The intro uses `bridge01bot/top.af` or
`downdog01bot/top.af`; those are different clips from the already-annotated build phase, so
build metadata is not evidence of intro contact. Body contact introduces no extra anatomy
or resource requirements. Slow pace retains the low-intensity voice policy, but its skin-contact
classification can now request generated contact sound and must be reviewed by ear.

Before treating the metadata as an accurate act filter, inspect both participants across the
whole introduction. Replace or extend the declarations if vaginal, oral, kissing or other
contacts occur. An undeclared act cannot be detected by `ExcludeActs`. Review the six existing
vaginal build/intense/climax declarations for completeness too. Do not use a dummy body contact
as a permanent substitute for that review.

`Acts = "vaginal"` intentionally rejects the current intro declarations. `ExcludeActs = "vaginal"`
prevents a pool start because its required ending contains vaginal acts. A route/constrained
request does not reserve an ending and instead rechecks later nodes as they are reached.
`OnlyActs` remains deferred.

Bridge and Down Dog both use the core `on_all_fours` pose, so either family's exit matches the
other's entry. Exact alignment, fit, continuity, audio, camera restoration and player/controller
interaction remain live acceptance work.

## Unconverted content

The four `osf_seduce_eagle/*` motion nodes have no Intimacy sidecars. The `Eagle` helper therefore
refuses under the current mandatory-sidecar rule, and `Random` omits Eagle. This pass does not
invent Eagle's contact, anatomy or pose semantics. Its motion and sound assets are unchanged;
a separate reviewed conversion is required to restore Intimacy admission.

Until then the two Eagle position choices are hidden in dialogue. Each requires the global
`SeduceEagleEnabled` (001173), which is 0; [tools/esm/Hide-EagleChoice.py](tools/esm/Hide-EagleChoice.py)
adds the global and the conditions. Restoring Eagle takes, in order: sidecars for its four nodes
(roles, entry act, entry and exit poses), body alignment checked in game as Bridge and Down Dog
had, an `eagle` position in the partner preference loop, and the global's default set to 1.

## Offline evidence

- Seven conversion-validator regression tests passed.
- The production semantic loader resolved all eight converted nodes and their segments.
- Payload validation retained 106 native beats and all 154 existing voice assets; comparison
  with the saved schema-3 motion baseline found no timing, navigation or unrelated-node changes.
- All 11 Seduce Papyrus sources/fragments compiled against the current Intimacy request types.
  The caller and framework PEX files are staged locally, with hashes in `receipt.json`.
- The only loader warnings are the existing optional `feet`/`legs` exposure regions without
  apparel consumers. No content error was reported.

Validation results and build logs are recorded under the sibling Intimacy repository's
`build/seduce-compatibility/`. Reproduce the checks with the commands in [BUILD.md](BUILD.md).
The exact source/PEX hashes and preserved input hashes are retained with that local receipt.
Offline checks establish structural compatibility and compilation only; visual review remains open.

# Expected plans

**Nothing produces these files yet.** They are written by hand, and there is no program. They say what `gewerk plan` has to print for three systems, in the form proposed in [docs/gewerk-plan.md](../../docs/gewerk-plan.md). The first code is written against them, so its first test is red. The form isn't decided.

## Where each value comes from

`spar` below is short for `spar instance --root <root> --format json <the .aadl files>`, run from the root of the repository. `rivet` runs in the project: here, or in `examples/two-parts`.

| Value | Command | Where in the output |
|---|---|---|
| `root` | `spar items --format json <files>` | every implementation with category `system` |
| `files` | none | the `.aadl` files handed to spar, `rivet.yaml`, `no-part.json` if there is one, and the files below `artifacts/` |
| `parts` | `spar` | each component with `PE_Build::Steps` |
| `path`, `classifier` | `spar` | the `name`s from the root down; `package` and `type_name` |
| `source` | `spar` | `PE_Build::Built_From` |
| `steps` | `spar` | `PE_Build::Steps`, in the order of the model |
| `output` | `spar` | `PE_Build::Fused_Into`, or null: the name then comes from the tool |
| `requirements` | `rivet list --type aadl-component --format json` | `allocated-from` links of `AADL-<package>-<type>` |
| `checks` | `rivet list --type verification --format json` | the ids with a `verifies` link to the requirement |
| `tool` | none | null: the one place that names the tool (DD-001) has no form yet |
| `exceptions` | none | `no-part.json`, unchanged; an empty list if there is no such file |
| `red` | none | gewerk's own rules. `source-missing`: `test -d <source>`, seen from the project |

Order: `parts` by path, `requirements`, `checks` and `exceptions` by id, `files` by name, `red` by reason and then by what. Only `steps` keeps the order of the model.

## Left out on purpose

The real plan also names the version of spar and the hash of each file. Both change with every edit, so a test compares them with `spar --version` and `shasum -a 256` at the time it runs.

## What to look at

- An empty list of checks is shown, not hidden. No requirement of gewerk has a test yet.
- All three plans are red, because no program and no example source exists.
- The example's requirements and tests are made up.
- In `two-parts-together`, the steps after `fuse` stand at both parts, as in the model, although they run once on the joined file. The plan doesn't solve that yet.

# Where things live

**Proposal, not decided yet.** Each kind of thing has one home. Everything else is a copy that can be made again.

| Thing | Home | Example |
|---|---|---|
| Tools in fixed versions | varve layer | synth, meld, loom, spar |
| Description of a step | the tool's own repository, shipped with the tool in the varve layer | what synth reads and writes, which settings it has, when its result counts as "nothing checked" |
| Settings a part needs | the project's model | memory protection on, stack size, target chip |
| Which parts exist, what they're made from, what is fused | the project's model | `control` and `safety` become one Wasm file |
| Board and chip descriptions used by several projects | varve layer | memory areas of a chip |
| Source and its dependencies | the project, cargo | `Cargo.lock` |
| Requirements, tests, proofs | the project, rivet | REQ-011 |
| Results kept for speed | gewerk's store, on this machine | the Wasm of an unchanged part |
| Record of a build | next to the result, signed for releases | which source, which tools, state of each step |
| Released parts | the project's release | `product.wasm` with its record |

## How they meet

1. The project pins one varve layer.
2. The layer brings synth and the description that belongs to exactly this version.
3. The model says that a part goes through synth, and with which settings.
4. gewerk checks the settings against the description. A setting that this version doesn't know is an error, and nothing is built.
5. A new layer can change the result, so it counts as a changed input and the affected parts are built again.

## What doesn't go into a layer

- **A project's architecture.** Otherwise each change to a project would need a new layer.
- **Stored results.** They are large, change all the time, and are trusted less than a signed layer.

## Open

- varve holds files of several kinds today, for example WIT packages. A kind for step descriptions doesn't exist yet.
- Form of the description: WIT for inputs and outputs, an AADL property set for the settings, plus a short sheet for the behaviour. To be tried with synth first.
- How one project uses another project's released part.

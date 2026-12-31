# Where things live

**Proposal, not decided yet.** Each kind of thing has one home. Everything else is a copy that can be made again.

| Thing | Home | Example |
|---|---|---|
| Tools in fixed versions | varve layer | synth, meld, loom, spar |
| Kind of step (the contract) | gewerk | `transcode`: Wasm in, machine code for a chip out, common settings, tests every tool must pass |
| How one tool does that step | the tool's own repository, shipped with the tool in the varve layer | synth offers `transcode`, and declares what it can do beyond the contract |
| Which tool does which step | one place in the project, explicit | `transcode` is done by synth |
| Settings a part needs | the project's model, in the words of the contract | memory protection on, stack size, target chip |
| Which parts exist, what they're made from, what is fused | the project's model | `control` and `safety` become one Wasm file |
| Board and chip descriptions used by several projects | varve layer | memory areas of a chip |
| Source and its dependencies | the project, cargo | `Cargo.lock` |
| Requirements, tests, proofs | the project, rivet | REQ-011 |
| Results kept for speed | gewerk's store, on this machine | the Wasm of an unchanged part |
| Record of a build | next to the result, signed for releases | which source, which tools, state of each step |
| Released parts | the project's release | `product.wasm` with its record |

## How they meet

1. The project pins one varve layer. A new synth version brings along how it is used.
2. The model says that a part is transcoded for a chip, with memory protection. It doesn't name synth.
3. One explicit line in the project says that synth does this step.
4. gewerk checks that the chosen tool offers everything the parts ask for. If something is missing, that is an error, and nothing is built.
5. The record names the tool that really ran, with its version.

## Extensions

A tool may do more than the contract. Then:

- the tool declares the extension by name;
- a part that needs it says so in the model;
- the part can then only be built with tools that declare the same extension.

Nothing is passed through silently. An undeclared setting is an error.

## Replacing a tool

Say another compiler takes over from synth. The one line in step 3 changes, and people who work on a part don't have to know. gewerk knows, and does three things:

1. It checks the contract and every extension in use.
2. It builds all affected parts again. Evidence about the old machine code doesn't carry over.
3. It shows the change in the record and in the comparison of planned and built.

"Compatible" is something to show, not to declare: the tool has to pass the contract's tests, and those tests must have been seen failing with a faulty tool.

## What doesn't go into a layer

- **A project's architecture.** Otherwise each change to a project would need a new layer.
- **Stored results.** They are large, change all the time, and are trusted less than a signed layer.

## Open

- varve holds files of several kinds today, for example WIT packages. A kind for step descriptions doesn't exist yet.
- Form of the contract: WIT for inputs and outputs, an AADL property set for the settings, plus tests for the behaviour. To be tried with `transcode` first, with synth and a second compiler: a contract with only one tool behind it is a guess.
- How one project uses another project's released part.

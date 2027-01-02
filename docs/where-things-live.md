# Where things live

**Decided on 1 January 2027, not built yet.** Each kind of thing has one home. Everything else is a copy that can be made again.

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
| Source of outside packages | varve layer, as signed copies | `serde` in one version |
| Built outside packages | cold part of the store, read-only | `serde` for one compiler and one chip |
| Which requirements a part has to fulfil | the project, rivet: `allocated-from` links of the part | `control` has EX-001 |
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

## When behaviour changes

| What changes | What happens |
|---|---|
| The interface: inputs, outputs or settings | The contract gets a new version. What doesn't fit is an error at once. |
| The behaviour, with the same interface | The tool's **code of behaviour** says so, and gewerk shows which parts rely on it. |
| The behaviour, and the tool doesn't say so | gewerk builds the same parts with the old and the new version and compares. An unannounced difference is red. |

The code of behaviour is a list the tool ships. Each entry has a fixed id, one sentence that can be checked, and a test. Made-up examples for `transcode`:

- `trap-on-division-by-zero`: a division by zero stops the program; it never returns a number.
- `no-silent-skip`: a function that can't be translated ends the run with an error.

A part names the entries it relies on. If one of them changes, somebody has to look at that part before the new version is used.

The list has a limit: it only holds what somebody thought of. The comparison of old and new finds more, but only on the inputs it runs.

## What doesn't go into a layer

- **A project's architecture.** Otherwise each change to a project would need a new layer.
- **Stored results.** They are large, change all the time, and are trusted less than a signed layer.

## Open

- varve holds files of several kinds today, for example WIT packages. A kind for step descriptions doesn't exist yet.
- Form of the contract: WIT for inputs and outputs, an AADL property set for the settings, plus tests for the behaviour. To be tried with `transcode` first, with synth and a second compiler: a contract with only one tool behind it is a guess.
- How one project uses another project's released part.

## gewerk from components (proposal, not decided)

gewerk itself is a small native core. It reads the plan, keeps the store and starts the steps. Everything else is a part behind a contract, and we choose per part how it is delivered:

| Way | Good for |
|---|---|
| Wasm component, run by kiln | Parts that read something, work it out and write a result. They see only what the step hands them. |
| The same component, turned into native code by synth | The same parts, where speed matters |
| Native program inside zwinger | Parts that start other programs, such as cargo |

A component can't start a program or open a file that it wasn't given. So the isolation we need for SC-1 comes with it, instead of being added later.

These stay native: the core of gewerk, zwinger, kiln as the runtime, cargo and rustc, and varve for the very first layer.

On 1 January 2027 the latest releases of kapsel (two parts of it), meld, loom, ordeal, plant, sieve, jig, sigil, scry and witness (its reporter) contain a Wasm build. rivet, synth and varve publish none, and spar publishes one for the browser only. Most of them are whole command line programs, not components with a typed interface. kiln runs them after `meld fuse`. Which of them really run there has to be tried one by one.

Start with the native programs, because they exist. A part moves to Wasm when both give the same result.

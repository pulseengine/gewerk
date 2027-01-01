# gewerk

gewerk builds a product from its architecture model, and compares what was planned with what was built.

**Status:** just started. This repository holds the hazards, the requirements and a first model. There's no program yet.

## The idea

- The **model** (AADL, read by spar) says which part comes from which source, which steps it goes through, and which parts end up in one Wasm file. Parts stay separate in the architecture even when they are fused.
- **cargo** builds inside a part. gewerk doesn't copy cargo's knowledge.
- gewerk decides one thing: does this part have to be built again? If all inputs are equal, it takes the stored file. If a rebuilt Wasm file is the same as before, the steps after it don't run.
- Every step ends in one named state. "Not checked" is never shown as a pass.

## What it puts together

| Task | Tool |
|---|---|
| Plan | spar |
| Tool versions | varve |
| Confinement | zwinger, kapsel |
| Compile | cargo |
| Fuse, optimize, transcode | meld, loom, synth |
| Prove, cover | ordeal, witness |
| Sign | sigil |
| Requirements and evidence | rivet |

How fast, how big and how trustworthy it has to be is in [docs/measures.md](docs/measures.md). Where each thing is kept is in [docs/where-things-live.md](docs/where-things-live.md). What comes first is in [docs/first-task.md](docs/first-task.md).

## Try the model

```sh
varve install
spar parse model/pe_build.aadl examples/two-parts/two_parts.aadl
rivet validate
```

Licence: Apache-2.0

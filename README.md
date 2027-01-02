# gewerk

gewerk builds a product from its architecture model, and compares what was planned with what was built.

**Status:** just started. This repository holds the hazards, the requirements and a first model. There's no program yet.

## The idea

- The **model** (AADL, read by spar) says which part comes from which source, which steps it goes through, and which parts end up in one Wasm file. Parts stay separate in the architecture even when they are fused.
- **cargo** builds inside a part. gewerk doesn't copy cargo's knowledge.
- gewerk decides one thing: does this part have to be built again? If all inputs are equal, it takes the stored file. If a rebuilt Wasm file is the same as before, the steps after it don't run.
- Every step ends in one named state. "Not checked" is never shown as a pass.

This way of working is called ProofOps, a word we take from [INSPECTA](https://loonwerks.com/projects/inspecta.html), a proof engineering project led by Collins Aerospace ([slides, 2025](https://sos-vo.org/system/files/2025-05/David_Hardin-hcss-25.pdf)).

**Compared with Bazel:** Bazel builds what its BUILD files say. gewerk is meant to take the plan from the architecture model and then show, requirement by requirement, what is in the built file and what was left out.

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

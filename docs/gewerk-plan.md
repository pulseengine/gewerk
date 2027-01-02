# `gewerk plan` (proposal, not decided, no code yet)

`gewerk plan` reads the model and writes down what has to be built and checked. It builds nothing and runs no check. Everything after it compares against this list.

## Input

1. **The model, through spar.** spar 0.51.0 already gives the parts as JSON, with typed values. Output for `tool`, cut to the two properties gewerk needs:

   ```console
   $ spar instance --root Gewerk::Product.host --format json model/pe_build.aadl model/gewerk.aadl
   "PE_Build::Built_From": {"kind": "string", "value": "crates/gewerk"},
   "PE_Build::Steps": {"kind": "list", "items": [{"kind": "enum", "value": "compile"}]}
   ```

2. **The requirements and their tests, through rivet** (`rivet list --format json`, `rivet get REQ-027 --format json`).
3. **The one place that names the tool for each step** (DD-001). Its form is still open.

**Missing today:** the model can't say which requirement a part fulfils, but REQ-011 and REQ-027 need that. Proposal: one more property in `PE_Build`, a list of requirement ids per part. spar passes such a list through; tried on a copy.

## Output

One JSON file, and the same as text. For each part: source, steps in order, the tool for each step, the file it ends up in, its requirements, and the checks planned for each requirement. It also names the spar version and the hash of every file read (REQ-012). The same input gives the same bytes.

## What makes it red

- spar or rivet is missing, fails, or returns no parts. An empty plan is never a pass.
- A part has steps but no source, or its source doesn't exist.
- A step, property or part type isn't declared. spar 0.51.0 accepts the step `weld` and a part of an unknown type without an error, so gewerk has to look itself until spar does.
- No tool is named for a step, or the tool doesn't offer it (REQ-019).
- A part has no requirement, a requirement has no part, or an id isn't known to rivet (REQ-011).
- A requirement in the trial has no planned check.

gewerk's own model would be red today: `crates/gewerk` doesn't exist, and its part names no requirement.

## The three runs of the [first trial](first-task.md)

The plan has to be **the same in all three runs**. It comes from the model and the links, never from what was switched on in the build.

| Run | What the plan gives | Who turns red |
|---|---|---|
| A, complete | the full list of requirements and checks | nobody: everything on the list is found, run and passed |
| B, code of one requirement left out | still lists this requirement for this part | the comparison with the built file, which names exactly this one |
| C, code present but wrong | names the test for this requirement | that test |

So `gewerk plan` alone can't pass the trial. Without it, B can't work: nobody would know that something is missing.

Not part of this proposal: writing `Cargo.toml` (DD-002) and who runs the checks (DD-004). Both are open.

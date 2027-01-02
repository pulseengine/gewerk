# First task: find out what we need, then build ourselves

## 1. Look before building

Everything proposed so far is open to challenge, this page included. Read the builds, tests, scripts and CI workflows of our projects and answer:

1. Which steps do we run, how often, and what does each one protect against? "Nobody knows" is an answer.
2. Which steps are the same thing written several times?
3. Which can go, and what would we lose?
4. What does a step need that a plain plan can't say? Each case is listed with its source.
5. Which of REQ-001 to REQ-027 does no real step need? Those are candidates for deletion.

The result is the **smallest** set of step kinds that covers what we keep. A step kind needs at least two real users, or it waits.

## 2. gewerk builds gewerk

The first product is gewerk itself.

| Stage | Built by | From |
|---|---|---|
| 0 | cargo alone | the source |
| 1 | stage 0 | the model in `model/` and the source |
| 2 | stage 1 | the same model and source |

- Stage 1 and stage 2 must be the same, byte for byte. If not, the difference is explained or it is red.
- `cargo build` without gewerk always stays possible (REQ-009), and its tests run against stage 1 too.
- Two equal stages show that the build is stable. They don't show that it is right: a fault that copies itself looks the same. That's why stage 0 comes from cargo alone, and planted faults have to be found.

## 3. In which order

1. The study, with numbers.
2. A model of gewerk itself: one program, its source, the step "compile".
3. `gewerk plan`, which reads this model ([proposal](gewerk-plan.md)).
4. `gewerk build` for this one program, then stages 1 and 2.
5. Only then a project other than gewerk.

This is the order for code. The model, the proposal for `gewerk plan` and its [expected output](../tests/expected-plan/README.md) are already written, as drafts ahead of the study. The study can still change them.

Stop and ask if the study shows that an existing tool covers what we keep.

## 4. The first trial on another project

One program goes through the whole chain three times: spar, gewerk, rivet, scry, witness, and the proofs it has.

| Run | What is changed | What has to happen |
|---|---|---|
| A | nothing | every requirement in the trial is found in the built file, and every planned check has run and passed |
| B | the code of one requirement is left out by configuration; its source and its links stay in place | the chain names exactly this requirement, from the built file |
| C | that code is present but wrong | the requirement's test fails |

Any other result for the requirement that is left out or broken means the idea has failed in its present form, and "unclear" counts as failed there. For the other requirements the number of unclear answers is reported. Red for another reason counts as failed too: a chain that is always red would pass a weaker test.

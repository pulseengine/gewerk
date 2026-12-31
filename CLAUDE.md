# CLAUDE.md for gewerk

gewerk is a build tool that reads its plan from an AADL model (spar), calls the tools that exist, and compares planned with built. Read `README.md` and `artifacts/` first.

## Rules

- Hazards and requirements come before code. Every change names its requirement.
- No recipe language: no conditions, loops, functions or command lines in a plan (REQ-010).
- Don't rebuild cargo's graph (REQ-003). Unknown input means build again (REQ-002).
- A check counts only once a planted fault has turned it red.
- Rust only. Main is changed through signed pull requests on green checks.
- The project is work in progress; make no production-ready claims.

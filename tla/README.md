# TLA+ fixtures

These specs check a TLA+ checker against the JSON models. Each one ports an example that already has a JSON model and a Python reference search, so one result can be compared with both. This is the corpus for the TLA+ reader in [#22](https://github.com/elecnix/stateright/issues/22).

`RequiredChecks.tla` is the first fixture. It ports `py/examples/required_checks.py`: one pull request with C required checks, where a run is queued on a head and a base, a runner starts it, it passes or fails, a push supersedes queued and running runs, and a re-run copies a finished run. `GREEN` picks the merge rule. `correct` is the right rule and the other three are seeded bugs.

The invariant under test is `GreenOnlyOnCurrentPass`: a green merge button implies that every check has a passed run on the current head and base.

## Configurations

Each file in `cfg/` sets the six constants. The names read `C<checks>H<pushes>B<retargets>R<runs>X<rerun>-<rule>`.

| Config | Rule | Result | Distinct states |
| --- | --- | --- | --- |
| `C1H3B0R4X0-correct` | correct | ok | 4,756 |
| `C1H3B0R4X0-stale` | stale | violated, 4 actions | |
| `C1H2B1R3X1-baseblind` | baseblind | violated, 4 actions | |
| `C1H2B0R3X1-latest` | latest | violated, 4 actions | |
| `C2H1B1R2X1-correct` | correct | ok | 15,965 |
| `C2H2B1R3X1-correct` | correct | ok | 3,752,047 |

The counts were measured with everystate 0.4.0 on one worker. The three `ok` counts match the reference search in `py/conformance.py`, and each seeded bug produces the same four-action counterexample there. `expected.json` records the same values for a test to read.

## Running

Any TLC-compatible checker reads the spec and a config:

```sh
everystate -workers 1 -config tla/cfg/C1H3B0R4X0-correct.cfg tla/RequiredChecks.tla
java -jar tla2tools.jar -config tla/cfg/C1H3B0R4X0-correct.cfg tla/RequiredChecks.tla
```

A `violated` case exits nonzero, as TLC does.

## The spec in outline

`Init` starts at head 0, base 0, and an empty run list per check. `Next` picks one action: `Push`, `Retarget`, `Queue(c)`, `Start(c)`, `Conclude(c, ok)`, or `Rerun(c, i)` when the configuration allows it. `GreenOnlyOnCurrentPass` is the invariant under test.

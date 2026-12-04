---- MODULE RequiredChecks ----
\* A port of py/examples/required_checks.py.
\* One pull request has C required checks. Each check keeps a list of runs,
\* and each run records the head and base it tested, and a status.
EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS C, H, B, R, RERUN, GREEN

VARIABLES head, base, runs
vars == <<head, base, runs>>

Checks == 1..C
Run(h, b, st) == [h |-> h, b |-> b, st |-> st]

Init == head = 0 /\ base = 0 /\ runs = [c \in Checks |-> <<>>]

Push ==
  /\ head < H
  /\ head' = head + 1
  /\ runs' = [c \in Checks |-> [i \in DOMAIN runs[c] |->
        IF runs[c][i].st \in {"queued", "running"}
        THEN [runs[c][i] EXCEPT !.st = "superseded"]
        ELSE runs[c][i]]]
  /\ UNCHANGED base

Retarget ==
  /\ base < B
  /\ base' = base + 1
  /\ UNCHANGED <<head, runs>>

Queue(c) ==
  /\ Len(runs[c]) < R
  /\ runs' = [runs EXCEPT ![c] = Append(@, Run(head, base, "queued"))]
  /\ UNCHANGED <<head, base>>

\* The first run of check c with status st.
First(c, st, i) ==
  /\ runs[c][i].st = st
  /\ \A j \in 1..(i - 1) : runs[c][j].st /= st

Start(c) ==
  \E i \in DOMAIN runs[c] :
    /\ First(c, "queued", i)
    /\ runs' = [runs EXCEPT ![c][i].st = "running"]
    /\ UNCHANGED <<head, base>>

Conclude(c, ok) ==
  \E i \in DOMAIN runs[c] :
    /\ First(c, "running", i)
    /\ runs' = [runs EXCEPT ![c][i].st = IF ok THEN "passed" ELSE "failed"]
    /\ UNCHANGED <<head, base>>

Rerun(c, i) ==
  /\ RERUN
  /\ Len(runs[c]) < R
  /\ runs[c][i].st \in {"passed", "failed", "superseded"}
  /\ runs' = [runs EXCEPT ![c] = Append(@, Run(runs[c][i].h, runs[c][i].b, "queued"))]
  /\ UNCHANGED <<head, base>>

Next ==
  \/ Push
  \/ Retarget
  \/ \E c \in Checks :
       \/ Queue(c)
       \/ Start(c)
       \/ \E ok \in BOOLEAN : Conclude(c, ok)
       \/ \E i \in DOMAIN runs[c] : Rerun(c, i)

Spec == Init /\ [][Next]_vars

Passed(run) == run.st = "passed"
Current(run) == run.h = head /\ (GREEN = "baseblind" \/ run.b = base)
Max(S) == CHOOSE m \in S : \A n \in S : n <= m

\* The green rule under test; "correct" is right, the other three are seeded bugs.
CheckGreen(g) ==
  CASE GREEN = "stale"  -> \E i \in DOMAIN g : Passed(g[i])
    [] GREEN = "latest" -> Len(g) > 0 /\ Passed(g[Len(g)])
    [] OTHER ->
         LET cur == {i \in DOMAIN g : Current(g[i])}
         IN cur /= {} /\ Passed(g[Max(cur)])

GreenOnlyOnCurrentPass ==
  (\A c \in Checks : CheckGreen(runs[c])) =>
    \A c \in Checks : \E i \in DOMAIN runs[c] :
      runs[c][i].h = head /\ runs[c][i].b = base /\ Passed(runs[c][i])
====

------------------------------ MODULE Counter ------------------------------
(* Adding to a counter in seq-kv while requests and replies can be lost or    *)
(* delayed for any time.                                                      *)
(*                                                                            *)
(* "Shared" has every node swap one total. "Owned" gives each node a subtotal *)
(* that only it swaps. Both are glomers.counter; one add here is one unit.    *)
(* A node waits for one reply at a time. When it stops waiting, the request   *)
(* may still be on its way and may still run.                                 *)
EXTENDS Integers, FiniteSets, TLC

CONSTANTS Nodes, MaxAdds, MaxCalls, Strategy

VARIABLES
    stored,     \* key -> number in the store
    total,      \* node -> units clients asked it to add
    known,      \* node -> the number it last learned, or None
    waiting,    \* node -> the call it waits for, or NoCall
    calls,      \* node -> calls made so far
    confirmed,  \* node -> units it told clients were added
    net         \* requests and replies on their way

vars == <<stored, total, known, waiting, calls, confirmed, net>>

None == -1
NoCall == 0
Keys == IF Strategy = "Owned" THEN Nodes ELSE {"total"}
Key(n) == IF Strategy = "Owned" THEN n ELSE "total"

RECURSIVE Sum(_, _)
Sum(f, S) == IF S = {} THEN 0 ELSE LET x == CHOOSE x \in S : TRUE IN f[x] + Sum(f, S \ {x})

Max(a, b) == IF a > b THEN a ELSE b

Init ==
    /\ stored = [k \in Keys |-> 0]
    /\ total = [n \in Nodes |-> 0]
    /\ known = [n \in Nodes |-> None]
    /\ waiting = [n \in Nodes |-> NoCall]
    /\ calls = [n \in Nodes |-> 0]
    /\ confirmed = [n \in Nodes |-> 0]
    /\ net = {}

Add(n) ==
    /\ total[n] < MaxAdds
    /\ total' = [total EXCEPT ![n] = @ + 1]
    /\ UNCHANGED <<stored, known, waiting, calls, confirmed, net>>

Send(n, m) ==
    /\ calls[n] < MaxCalls
    /\ calls' = [calls EXCEPT ![n] = @ + 1]
    /\ waiting' = [waiting EXCEPT ![n] = calls[n] + 1]
    /\ net' = net \cup {[node |-> n, call |-> calls[n] + 1] @@ m}

Wants(n) == IF Strategy = "Owned" THEN known[n] # total[n] ELSE confirmed[n] < total[n]

Ask(n) ==
    /\ waiting[n] = NoCall
    /\ Wants(n)
    /\ IF known[n] = None
       THEN Send(n, [kind |-> "read"])
       ELSE Send(n, [kind |-> "swap", from |-> known[n],
                     to |-> IF Strategy = "Owned" THEN total[n] ELSE known[n] + 1])
    /\ UNCHANGED <<stored, total, known, confirmed>>

Run(m) ==
    /\ m.kind \in {"read", "swap"}
    /\ LET k == Key(m.node)
           ok == m.kind = "swap" /\ stored[k] = m.from
           reply == IF m.kind = "read" THEN [kind |-> "value", value |-> stored[k]]
                    ELSE IF ok THEN [kind |-> "swapped", value |-> m.to]
                    ELSE [kind |-> "refused"]
       IN /\ stored' = IF ok THEN [stored EXCEPT ![k] = m.to] ELSE stored
          /\ net' = (net \ {m}) \cup {[node |-> m.node, call |-> m.call] @@ reply}
    /\ UNCHANGED <<total, known, waiting, calls, confirmed>>

Lose(m) ==
    /\ net' = net \ {m}
    /\ UNCHANGED <<stored, total, known, waiting, calls, confirmed>>

GiveUp(n) ==
    /\ waiting[n] # NoCall
    /\ waiting' = [waiting EXCEPT ![n] = NoCall]
    /\ known' = [known EXCEPT ![n] = None]
    /\ UNCHANGED <<stored, total, calls, confirmed, net>>

Receive(m) ==
    /\ m.kind \in {"value", "swapped", "refused"}
    /\ net' = net \ {m}
    /\ LET n == m.node
           current == waiting[n] = m.call
           learned == IF m.kind = "refused" THEN None ELSE m.value
       IN IF ~current THEN UNCHANGED <<known, waiting, confirmed>>
          ELSE /\ waiting' = [waiting EXCEPT ![n] = NoCall]
               /\ IF Strategy = "Owned"
                  THEN /\ known' = [known EXCEPT ![n] = learned]
                       /\ confirmed' = [confirmed EXCEPT ![n] = Max(@, learned)]
                  ELSE /\ known' = [known EXCEPT ![n] = IF m.kind = "value" THEN learned ELSE None]
                       /\ confirmed' = [confirmed EXCEPT ![n] =
                              IF m.kind = "swapped" THEN @ + 1 ELSE @]
    /\ UNCHANGED <<stored, total, calls>>

Next ==
    \/ \E n \in Nodes : Add(n) \/ Ask(n) \/ GiveUp(n)
    \/ \E m \in net : Run(m) \/ Lose(m) \/ Receive(m)

Spec == Init /\ [][Next]_vars

(* Nothing is counted that no client asked for.                               *)
NothingInvented == Sum(stored, Keys) <= Sum(total, Nodes)

(* An addition is confirmed only once the store holds it.                     *)
ConfirmedIsStored == Sum(confirmed, Nodes) <= Sum(stored, Keys)

(* A node with nothing left to do is right about the store, whatever is still *)
(* on its way.                                                                *)
SettledIsExact ==
    Strategy = "Owned" =>
        \A n \in Nodes :
            waiting[n] = NoCall /\ known[n] = total[n] => stored[n] = total[n]

(* A late swap never takes the store back.                                    *)
NeverFalls == [][\A k \in Keys : stored'[k] >= stored[k]]_vars
=============================================================================

# Running and understanding Gossip Glomers in Hirsel

[Fly.io and Kyle Kingsbury’s challenges](https://fly.io/dist-sys/) define the workloads. [Maelstrom](https://github.com/jepsen-io/maelstrom) supplies the external test harness. These are acceptance criteria for our independent solutions. The linked exercises are the originals. Keep the [credits](README.md) visible in the guide and playground, link every solution to its exercise, and preserve authorship and applicable licenses for reused material.

## One protocol, three ways to observe it

Write each algorithm once. Give the same Hirsel state transition code typed requests, replies and timer events. Let it emit messages and schedule work. Keep network I/O, clock access, rendering and test assertions outside this code. Keep the simplest examples short enough to follow without reading a framework.

- **Real processes.** A small reusable Hirsel package implements the [wire protocol](https://github.com/jepsen-io/maelstrom/blob/v0.2.4/doc/protocol.md). Each node is its own executable process. Read newline-delimited JSON, handle init and correlation IDs, flush complete replies to stdout and log only to stderr. Keep receiving while waiting for replies. Test interleaved clients, late or duplicate responses, expiration, malformed input and clean EOF. Use standard codecs, collections, timers and concurrency primitives. Keep challenge policies out of this package.
- **Deterministic tests.** Drive that code with std.sim. Record the seed, configuration, client operations, fault schedule and delivered events. Replay the same decisions to the same observations. Model service dependencies explicitly, including the different guarantees of seq-kv and lin-kv. Keep simulated service assumptions visible. A replay of our simulator and a history observed by Maelstrom are separate kinds of evidence.
- **Playground.** Build a separate Hirsel UI consumer. Start with a live 25-node broadcast. Let a reader send a value, cut and heal the network, delay or drop a message, pause, step and rewind. Show node knowledge, messages in flight, outstanding retries and convergence. Compare simple and optimized strategies with the same client inputs and fault schedule. Derive displays from recorded protocol events. Rewinding must restore actual state. Show the seed, distinguish simulated time from wall time, and provide repeatable launch instructions.

## Acceptance matrix

Run the command on each linked Fly page with the corresponding Hirsel binary. Preserve the workload, flags and any prescribed service. The table highlights what to verify in addition to the checker result. Stages may share code. Make each one individually runnable and explain what changes.

| Stage | What must be demonstrated |
| --- | --- |
| [1 · Echo](https://fly.io/dist-sys/1) | One node. A real request round trip preserves the payload and correlates the reply. |
| [2 · Unique IDs](https://fly.io/dist-sys/2) | Three nodes remain available during partitions. IDs stay unique without coordination. State the node identity and lifetime assumptions. |
| [3a · Local broadcast](https://fly.io/dist-sys/3a) | One node. Duplicate delivery has no effect on the set. |
| [3b · Replication](https://fly.io/dist-sys/3b) | Five nodes. All learn values initially submitted to different nodes. |
| [3c · Recovery](https://fly.io/dist-sys/3c) | Five nodes under partitions. Lose the first delivery, heal and demonstrate convergence without another client write. |
| [3d · Low latency](https://fly.io/dist-sys/3d) | 25 nodes, rate 100, 100 ms latency. Server messages per operation below 30, median stable latency below 400 ms and maximum below 600 ms. |
| [3e · Low traffic](https://fly.io/dist-sys/3e) | Same load. Server messages per operation below 20, median stable latency below 1 s and maximum below 2 s. |
| [4 · Grow-only counter](https://fly.io/dist-sys/4) | Stateless nodes using Maelstrom seq-kv. Exercise races and uncertain replies. Check every node’s final read after quiescence. |
| [5a · Local log](https://fly.io/dist-sys/5a) | Test send, poll, commit and list committed offsets across independent keys on one node. |
| [5b · Replicated access](https://fly.io/dist-sys/5b) | Two nodes, lin-kv permitted. Check concurrent appends to one key, visible order and offset commits across nodes. |
| [5c · Efficient log](https://fly.io/dist-sys/5c) | Compare with 5b under identical load. Show message reduction, contention, latency and availability, with all correctness checks intact. Explain any trade-off. |
| [6a · Local transactions](https://fly.io/dist-sys/6a) | One node, total availability, read uncommitted. Check multi-operation reads and writes, including reads of earlier writes within a transaction. |
| [6b · Distributed transactions](https://fly.io/dist-sys/6b) | Two nodes, read uncommitted. Run both the ordinary and partitioned total-availability commands. |
| [6c · Read committed](https://fly.io/dist-sys/6c) | Two nodes, total availability under partition, read committed. Use ASCII `--nemesis partition` in place of the typographic dash on Fly’s page. Show that the fault fired. |

Use Maelstrom’s server message counts and stable latency for 3d and 3e. Client acknowledgment latency measures a different interval. Also check the efficient variants under partition for safety and eventual recovery. Score performance separately under Fly’s prescribed clean workload.

## Evidence a reader can reproduce

1. **Start from a fresh checkout.** Document toolchain, dependencies, grants, the exact Maelstrom release and setup. Provide one supported way to build and run any stage, run the full suite, replay a seed, and open the playground. Keep generated binaries, downloaded tools and raw histories out of Git.
2. **Make failure visible.** Include a small failing example in a test for each family and show the checker catches it. For broadcast, disable repair in the test, lose a send and observe the missing value. Replay with repair enabled. Preserve indeterminate outcomes such as an unacknowledged write that might have committed. Apply linearizability checks only to contracts requiring them.
3. **Check a difficult invariant twice.** Use a bounded TLA+ model for a protocol interleaving and a Lean proof for a useful algebraic invariant where appropriate. Tie the properties to executable cases and state assumptions, bounds, commands and results. Distinguish model checks, proofs and observed histories.
4. **Report what ran.** For each stage capture the candidate revision, harness version, command, host, actual completed operations, faults, checker verdict and relevant metrics. Missing or inconclusive evidence stays visible. Repeat performance cases and report spread. Use hirsel prof for separate CPU and allocation attribution. Keep profiler overhead outside scored runs.
5. **Teach the trade-offs.** For each family give a short walkthrough, the simplest approach, a failure trace, the repair and its cost. Keep a concise summary linking actual evidence. Anyone should be able to reproduce the first result before learning the rest of the system.

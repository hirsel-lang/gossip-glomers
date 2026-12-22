# Evidence

All 14 stages pass the external Maelstrom 0.2.4 checker, including both runs of stage 6b and the partition run of 6c. Three deliberately weak protocols are rejected. [The guide](guide.md) explains how to repeat every run.

## Which run was where

| What | Nodes built from | Machine | Java |
| --- | --- | --- | --- |
| Stages 1 to 6b | `7717f9a3df` | A shared 32-thread workstation under heavy load | 21 |
| 6b-partition, 6c, the extra partition runs, the weak protocols | `7717f9a3df` | A shared build server, AMD EPYC 7401P | 25 |
| Timing of 3d and 3e | `7717f9a3df` | A machine reserved for the run, Intel i9-13900 | 21 |
| Timing of 5b and 5c | `8550752e26` | The same reserved machine | 21 |

The nodes were built in release mode with Hirsel `e09c93aa9e`. The two node revisions differ in one file, `broadcast.hirsel`, which 5b and 5c do not use.

The two shared machines were busy with other work. Their runs show what is correct, not what is fast. Only the reserved machine is used for latency.

## The 14 stages

| Stage | Verdict | Completed | Failed | Unknown | Availability | Messages per operation | Partitions |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Pass | 51 | 0 | 0 | 1.0000 | 0 | – |
| 2 | Pass | 19,372 | 0 | 0 | 1.0000 | 0 | 9 of 15 |
| 3a | Pass | 189 | 0 | 0 | 1.0000 | 0 | – |
| 3b | Pass | 193 | 0 | 0 | 1.0000 | 5.72 | – |
| 3c | Pass | 191 | 0 | 0 | 1.0000 | 2.79 | 1 of 1, 138 lost |
| 3d | Pass | 1,970 | 0 | 0 | 1.0000 | 24.19 | – |
| 3e | Pass | 1,956 | 0 | 0 | 1.0000 | 2.49 | – |
| 4 | Pass | 1,891 | 0 | 0 | 1.0000 | 5.78 | 8 of 13 |
| 5a | Pass | 14,626 | 0 | 5 | 0.9997 | 0 | – |
| 5b | Pass | 14,023 | 0 | 8 | 0.9994 | 7.25 | – |
| 5c | Pass | 4,391 | 0 | 8 | 0.9982 | 2.66 | – |
| 6a | Pass | 5,228 | 0 | 0 | 1.0000 | 0 | – |
| 6b | Pass | 5,597 | 0 | 0 | 1.0000 | 2.41 | – |
| 6b-partition | Pass | 13,058 | 0 | 0 | 1.0000 | 2.41 | 2 of 10, 6 lost |
| 6c | Pass | 13,898 | 0 | 0 | 1.0000 | 0.71 | 9 of 11, 33 lost |

- **Completed** counts every client operation, not only writes. Without a partition, the unknown operations are Maelstrom's own client crashes.
- **Messages per operation** is Maelstrom's count for traffic between servers, divided by all operations. It includes messages to `seq-kv` and `lin-kv`, and messages that a partition later dropped.
- **Partitions** shows how many of the cuts separated two nodes, and how many messages between nodes were provably lost. In stages 2 and 4 nodes never talk to each other, so there is nothing to lose.

`stages list` prints the exact Maelstrom arguments. The two- and three-node partition stages add `--nemesis-interval 1` to the original command, because at the default interval a 20 second run has one partition or two, and each has about an even chance of separating nobody. One earlier run of 6b passed Maelstrom's checker with three partitions that all separated nobody. It was counted as a failure and run again.

## Latency and message cost

Three runs each on the reserved machine, in changing order. Every value of the three is shown.

| Stage | Limit | Messages per operation | Median stable latency | Maximum |
| --- | --- | --- | --- | --- |
| 3d | < 30, < 400 ms, < 600 ms | 23.98, 24.14, 23.64 | 178, 176, 177 ms | 200, 207, 200 ms |
| 3e | < 20, < 1 s, < 2 s | 2.34, 2.52, 2.44 | 432, 419, 431 ms | 642, 617, 636 ms |

Stable latency is the time from a value's confirmation until every node shows it. Confirmation itself took a median of 38 to 46 ms in 3d and 1 ms in 3e. In 3d the hub writes 24 messages for every value before it gets to the next request.

### 5b against 5c

The same load and machine, three runs each:

| | 5b, a slot per message | 5c, an owner per key |
| --- | --- | --- |
| Messages per operation | 6.59, 6.95, 6.80 | 2.55, 2.50, 2.47 |
| Completed operations | 18,638, 18,678, 18,520 | 18,514, 18,624, 18,672 |
| `send`, median | 0.42, 0.42, 0.43 ms | 0.44, 0.44, 0.42 ms |
| `send`, 99th percentile | 1.8, 1.7, 1.8 ms | 1.2, 1.2, 1.1 ms |
| `poll`, median | 0.37, 0.37, 0.36 ms | 0.38, 0.37, 0.35 ms |
| Unknown, all client crashes | 7, 6, 6 | 6, 6, 7 |

5c sends about 63% fewer messages, and its slowest sends are faster. In the logged runs on the shared machine, 5b lost 5,019 of 13,535 swaps to another node, and 5c lost none of 2,622. The price is that a key depends on its owner, which shows under partitions below.

## Under partitions

These runs are not part of the original stages. They show what the efficient protocols do when the network splits.

| Stage | Verdict | Completed | Failed | Unknown | Availability | Messages per operation | Partitions |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 3d-partition | Pass | 1,970 | 0 | 0 | 1.0000 | 12.24 | 1 of 1, 630 lost |
| 3e-partition | Pass | 1,952 | 0 | 0 | 1.0000 | 1.70 | 2 of 2, 360 lost |
| 5c-partition | Pass | 7,378 | 19 | 30 | 0.9934 | 2.44 | 8 of 10, 43 lost |

- 3d and 3e keep answering everything. A value waits for the cut to heal, so stable latency has a median of 7.6 s and 4.4 s, and a maximum of 17.9 s and 15.6 s. The limits for 3d and 3e do not apply here.
- 5c cannot serve a key while its owner is out of reach. That cost 19 refused polls and 24 sends with an unknown outcome. The other six unknowns are client crashes.

An earlier 3d failed this run: 183 messages per operation, a hub that never answered its last read, and Maelstrom's verdict `false`. [The guide](guide.md#3-broadcast) describes the cause and the repair.

## Weak protocols that are rejected

| Stage | Verdict | Completed | Failed | Unknown | Availability | Messages per operation | Partitions |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 3c-once | Rejected | 189 | 0 | 0 | 1.0000 | 1.28 | 4 of 4, 77 lost |
| 5b-local | Rejected | 13,873 | 0 | 9 | 0.9994 | 0 | – |
| 6c-each | Rejected | 1,919 | 0 | 0 | 1.0000 | 2.42 | – |

| Run | What Maelstrom found | What the extra checks found |
| --- | --- | --- |
| 3c-once | Lost values | The same values, by node |
| 5b-local | Conflicting offsets | Committed offsets that vanish or go out of range |
| 6c-each | G1b, an intermediate read | The reading and the writing transaction |

## Simulator, model and proof

| Check | Result |
| --- | --- |
| `test laws` | 18 laws pass. Storms with delay, loss and partitions run over several seeds for each repaired protocol. |
| `test tools/stages`, `test packages/checks`, `test playground` | 6, 4 and 2 pass. The first two run each rule against a history that breaks it. |
| `replay`, weak protocols | `broadcast-once 3`, `counter-shared 1`, `log-local 1` and `txn-each 2` each print a failure and exit with 1. |
| `stages pipe` | The echo process survives a malformed line, a 300,000-byte line and a missing final newline, then exits with 0. |
| TLC, `CounterShared` | Violates `NothingInvented` after 13 states, as intended. |
| TLC, `CounterOwned` | No violation in 217,156 states, depth 25. |
| TLC, `CounterOwnedDeep` | No violation in 98,001 states, depth 24. |
| Lean, `VersionProofs` | Builds without warnings. Uses only the axioms `propext`, `Classical.choice` and `Quot.sound`. |

## Where the time goes

Profiles were taken outside the scored runs, with `tools/load` as input.

- **`broadcast_batched`, 20,000 operations:** 94% of CPU time writes lists of integers as JSON, because every read returns all values. Each integer makes a temporary string. Peak live memory with 4,000 operations is 4.2 MB.
- **`txn_final`, 20,000 transactions:** 65% decodes messages, 49% inside the JSON parser, and 22% writes replies. Peak live memory is 410 KB.
- **`log_owners`:** not profiled. It needs a live `lin-kv`.

## Limits

- Maelstrom runs cannot be repeated exactly. A pass covers the interleavings that happened.
- 3d and 3e are timed, so their messages are not logged and replies are not matched to requests.
- Cycles that depend on the order of writes are found only by Elle. The simulator law and the Lean proof show that nodes agree on that order, not that a history is free of cycles.
- The simulator repeats messages only through retries. It never duplicates one by itself.
- Nodes are never killed under Maelstrom. Restarts are covered by a law for unique IDs only.

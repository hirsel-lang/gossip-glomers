# Guide

This repository solves the 14 stages of [Gossip Glomers](https://fly.io/dist-sys/), written by [Kyle Kingsbury](https://aphyr.com/) and [Ben Johnson](https://github.com/benbjohnson) for [Fly.io](https://fly.io/). [Maelstrom](https://github.com/jepsen-io/maelstrom), built on [Jepsen](https://jepsen.io/), runs and judges the nodes. The walkthroughs below give the answers away, so try the challenges first if you want to solve them yourself.

Each algorithm is one state machine in [`packages/glomers`](../packages/glomers). You can watch that same code in three places: as real processes under Maelstrom, in a simulator that replays a seed exactly, and in a page where you cut the network and step back in time.

## Set up

You need Linux on x86-64 and these tools:

- Hirsel, with `HIRSEL` set to the path of its executable. The runs in [the evidence](evidence.md) name the exact build.
- A Java runtime, version 11 or later. These runs used Temurin 21.
- `gnuplot` and `dot` (from Graphviz) on the `PATH`. Maelstrom draws its plots with them.
- [Maelstrom 0.2.4](https://github.com/jepsen-io/maelstrom/releases/tag/v0.2.4). The archive's SHA-256 is `301ec71d6b12af0d765edb413f5cf5aa1046b5609bd4e31376a0b549548e5799`.

Unpack Maelstrom outside this checkout. Then, from the root of the checkout:

```sh
export HIRSEL=/path/to/hirsel
MAELSTROM=/path/to/maelstrom JAVA=$(readlink -f "$(command -v java)") "$HIRSEL" run tools/setup
```

This writes `.bin/exec.hdata`, a list of the exact programs and arguments the stage runner may start. It holds paths of your machine and stays out of Git, like everything else in `.bin`, `.runs` and `dist`. Dependencies are pinned in `hirsel.lock`. The UI comes from a pinned Git commit, which needs access to that repository the first time.

## Run the stages

```sh
stages() {
  "$HIRSEL" run tools/stages --dir . --grant Stdout --grant Clock --grant Tasks \
    --grant 'Exec=.bin/exec.hdata java,hirsel,git,uname,echo' -- "$@"
}
stages list         # every stage with its exact Maelstrom arguments
stages build        # build the nodes in release mode
stages run 1        # run one stage
stages run all      # run everything
stages judge all    # judge the stored runs again
stages pipe         # feed the echo node through a plain pipe
```

`run` starts Maelstrom, reads its results and history, and prints `PASS`, `FAIL` or `REJECTED`. `REJECTED` is what a deliberately weak protocol should get. Each run stays in `.runs/STAGE/store`, with Maelstrom's own report next to a note of the revision the nodes were built from.

A stage passes only if:

1. Maelstrom's checker says `:valid? true`. An unknown result is a failure.
2. Its limits hold, for stages 3d and 3e.
3. A partition really separated two nodes, for stages with `--nemesis partition`. With two nodes, about half of Maelstrom's partitions separate nobody, so the two- and three-node stages partition every second.
4. The [extra checks](#what-is-checked-beyond-maelstrom) hold.

Don't rebuild, or run `tools/setup`, while stages are running.

## Test and replay without Maelstrom

The laws run the same state machines in the simulator, with seeded delays, losses and partitions:

```sh
"$HIRSEL" test laws --all -j 2 --test-timeout 300
```

To run a single law, name it. This one loses a value without repair, then keeps it with repair:

```sh
"$HIRSEL" test laws --all --exact local/glomers_laws@0/broadcast/a_partition_loses_a_value_until_repair_is_on -j 2 --test-timeout 300
```

To print every event of a seed and what went wrong:

```sh
"$HIRSEL" run tools/replay -- broadcast-once 3
```

The same family and seed always print the same bytes. The program exits with status 1 when a property fails. Run it without arguments to list the families.

A replay shows what the simulator did, not what Maelstrom did. Maelstrom's runs depend on real threads and clocks and cannot be repeated exactly.

## Open the playground

The playground needs the policy that `tools/setup` writes and the nodes that `stages build` builds. Build the page and its server:

```sh
"$HIRSEL" sdk ts playground --target wasm32-unknown-unknown -o dist/sdk
"$HIRSEL" assets export playground --from ui_host_web --output dist/assets
LIVE='.bin/live.hdata echo,unique_ids_count,unique_ids,broadcast_once,broadcast,broadcast_batched,counter_shared,counter,log_local,log_owners,txn_each,txn_final'
"$HIRSEL" build tools/live --grant Dir=. --grant 'Net=Listen 127.0.0.1/32 0-65535' \
  --grant Clock --grant Tasks --grant Stdout --grant "Exec=$LIVE" -o .bin/playground_server
.bin/playground_server "--hirsel-exec=$LIVE" 8790
```

`dist/sdk` and `dist/assets` must not exist yet. The last command prints the address. It serves this machine only. To put it behind a proxy, add the address people will use, such as `https://example.org:8476`, after the port. Build the server again whenever `.bin/live.hdata` changes, because the build fixes its contents.

### Live challenges

Each challenge has a tab, and its nodes are real processes: the programs in [`nodes`](../nodes) that Maelstrom also tests. The server starts them, carries their messages and answers for the key-value stores. Everyone who opens a challenge shares its nodes, and they stop 10 seconds after the last viewer leaves.

Most tabs run two programs side by side, a simple one that fails and the one that repairs it. Try **Broadcast**:

1. Press **Show the failure**. The page sends a value, cuts the network, sends another and heals the network. One side ends as **Broken**, the other as **Holds**.
2. Click a node to send it a value yourself. Use **Cut the network** and **Heal it** at any moment.
3. Press **Pause**, choose **Quarter** or **1/20**, or drag the slider to look back. This changes only what you see. The nodes keep running, and **Back to now** catches up with them.

The page judges what the nodes answered. Maelstrom does not run here, so none of this is a Maelstrom result. [The evidence](evidence.md) has those.

To run every demonstration without a browser and compare the outcomes with what the page promises:

```sh
.bin/playground_server "--hirsel-exec=$LIVE" check
```

### Simulator

The last tab runs no processes. It simulates two clusters of 25 nodes in the page, with the same values, the same cuts and the same seed. The first passes every value along a grid at once, as in stage 3c. The second collects values for 250 ms and sends them through a hub, as in stage 3e. Its clock is simulated time.

1. Click a node to send a value and let it spread. The number in each node counts the values it knows.
2. Press **Cut 10 from 15**, then send another value. Cut links turn red.
3. Press **Heal**. Both clusters catch up. Compare how many messages and how much time that took.
4. Press **Pause** and drop or delay a message on one side. **Next event** moves one step at a time.
5. Press **Back 50 ms** or drag the slider. Here the nodes' state goes back too, because the page replays the recorded inputs from the start.

## Write a node

[`packages/maelstrom`](../packages/maelstrom) holds the wire protocol: message envelopes, `init`, message IDs, replies, deadlines and errors. It does no input or output. You supply a codec for your message bodies and one function that handles events:

```
fn on(mut s: (), mut n: maelstrom.node.Node[Body, ()], take e: maelstrom.node.Event[Body, ()]) {
    if let Asked(request, Echo(take payload)) = e {
        maelstrom.node.reply(mut n, request, EchoOk(take payload))
    }
}
```

`call` sends a request and later brings back your note in `Answered` or `Failed`. The node keeps handling messages in between. A reply that comes after the deadline is dropped, so your code sees each request end once.

[`packages/maelstrom_stdio`](../packages/maelstrom_stdio) runs such a program as a process on standard input and output, and [`packages/maelstrom_sim`](../packages/maelstrom_sim) runs a cluster of them in memory with `seq-kv` and `lin-kv`. [`nodes/echo`](../nodes/echo) is the smallest complete node.

## The stages, one family at a time

### 1. Echo

The node returns the payload it was sent. What matters here is the plumbing: every reply names its request, a malformed line does not stop the node, and the end of input ends it cleanly.

`stages pipe` checks this on the real process. It once failed: a line longer than 64 KB filled the input buffer, the node took that for the end of input and exited with status 0 while messages were still coming. The buffer now grows with the line.

### 2. Unique IDs

**Simplest approach.** Count up, and put the node ID in front. No messages between nodes are needed, so partitions cannot matter.

**How it fails.** Restart the process and the count starts at zero again. The law `ids/a_restarted_node_repeats_ids_unless_its_start_is_marked` shows the repeat.

**Repair.** An ID is `node-start-count`, where `start` is a number drawn when the process starts.

**Cost and assumptions.** IDs are longer and have no global order. They are unique as long as no two nodes share an ID at the same time and no two starts of one node draw the same random 64-bit number. Nothing is stored, so nothing has to survive a crash.

### 3. Broadcast

**Simplest approach.** Pass each new value on to the neighbours, once.

**How it fails.** One lost message is a lost value. `replay broadcast-once 3`:

```
0 ms  #10 c5 -> n4 {"type":"broadcast","message":0}
0 ms  #16 n4 -> n3 {"type":"gossip","messages":[0]}
29 ms  #18 n3 -> n2 {"type":"gossip","messages":[0]}
63 ms  #19 n2 -> n1 {"type":"gossip","messages":[0]}
63 ms  #19 lost: the network lost it
...
PROBLEM n0 lacks 0
PROBLEM n1 lacks 0
```

Maelstrom rejects the same protocol in run `3c-once`.

**Repair (3c).** Remember what each neighbour has not confirmed and send it again after half a second. Values are a set, so a repeat does no harm.

**Making it fast (3d).** Every node talks only to the first node, which passes values on. Two hops reach everyone, and a value costs 24 messages and 24 confirmations.

**Making it cheap (3e).** Collect values for 250 ms and send them together. That adds up to 250 ms on each of the two hops and divides the messages by the number of values that share one.

**The price.** The hub is a single point of failure. If it is cut off, values wait at the other nodes until the cut heals, although every node still accepts and answers. If it stops for good, nothing spreads.

**A repair that made things worse.** The first version repeated every unconfirmed message on its own timer. In a ten second partition of 25 nodes that grew to 183 messages per operation. The hub fell so far behind that it never answered its last read, and Maelstrom rejected the run. A silent neighbour now gets one message at a time with everything it is owed. The law `broadcast/a_long_partition_does_not_multiply_repeats` counts them.

### 4. Counter

**Simplest approach.** Keep one total in `seq-kv` and add to it with compare-and-swap.

**How it fails.** A swap can succeed while its reply is lost. The node cannot tell, tries again and counts the addition twice. `replay counter-shared 1`:

```
4074 ms  #1003 n1 -> seq-kv {"type":"cas","key":"total","from":206,"to":211}
4092 ms  #1008 seq-kv -> n1 {"type":"cas_ok"}
4092 ms  #1008 lost: the network lost it
...
PROBLEM node 1 reports 261, not 241
PROBLEM node 2 reports 256, not 241
```

The run loses eight such replies. Their additions sum to 20, which is the whole excess.

Node 2 also shows the second trap. `seq-kv` is only sequentially consistent, so a read may be old.

**Repair.** Each node owns a subtotal that only it writes. After a lost reply it reads its own key: subtotals only grow, so the stored number says whether the swap happened. Before reading the others, a node writes to the store, which forces it to see everything stored before that write.

**Cost.** A read asks for one key per node and does one write first. Maelstrom's checker for this stage only looks at the final reads.

### 5. Logs

**One node (5a).** A list per key in memory. Offsets are positions.

**How it fails with two nodes.** Both give offset 0 to different messages. `replay log-local 1` ends with `a/0 holds 2 and 4`, and Maelstrom rejects run `5b-local`.

**Repair (5b).** Every offset is its own key in `lin-kv`, created at most once. A node writes to the first slot it has not seen filled. If another node was faster, it takes the next one. The swap expects either nothing or its own entry, so repeating it after a lost reply is safe.

**Making it cheaper (5c).** Each key has one owner. Other nodes forward to it. The owner puts all waiting messages into one write and answers polls from memory.

**The trade-off.** Appends by several nodes no longer race for the same slot. In return a key is unavailable while its owner is down or cut off from the asking node. With 5b any node can serve any key as long as it reaches `lin-kv`. The [evidence](evidence.md) compares both under the same load.

A request that gets no answer in time stays unknown. It is reported that way and never counted as a failure or a success. Without partitions, the few unknown operations in the log stages are Maelstrom's own client crashes, which it always records that way.

### 6. Transactions

**One node (6a).** Run a transaction from start to end without giving way to anything else.

**Simplest approach for several nodes (6b).** Answer from local state and send each write to the others as it runs, again and again until they confirm. Every write carries a version: a logical clock, the node and the position in the transaction. The newest version of a key wins everywhere. That is enough for read uncommitted, also under partitions.

**How it fails read committed (6c).** Another node can see a write that its own transaction replaced a moment later. `replay txn-each 2`:

```
1026 ms  #179 c1 -> n0 {"type":"txn","txn":[["w",0,42],["w",0,43],["w",0,44],["w",2,45]]}
2608 ms  #412 n0 -> n2 {"type":"replicate","changes":[[0,42,19,0,0]]}
2653 ms  #418 n2 -> c3 {"type":"txn_ok","txn":[["r",4,68],["r",0,42],["r",0,42],["w",3,110]]}
PROBLEM transaction 80 read 42 at 0, which 32 replaced
```

Maelstrom rejects the same protocol in run `6c-each`, where Elle calls it G1b.

**Repair.** Send only the last write to each key, with all keys of the transaction in one message.

**Cost and limits.** Every node answers at once, also when it is cut off. In return, two nodes can disagree until messages get through, and of two concurrent writes one is lost. Read committed allows this. It is not snapshot isolation or serializability.

## What is checked beyond Maelstrom

Maelstrom's verdict decides the stage. These checks are stricter than some of the stages ask for, and are printed on a separate line, `beyond Maelstrom`. A run also fails when one of them fails or cannot be decided.

- **Answers.** Every reply names an open request to that node. Echo returns exactly what was sent. A request without a reply counts as unknown.
- **Availability.** Each node completes operations, also while a partition cuts it off.
- **Broadcast.** Reads hold no value twice and none that nobody sent. Every node answers its last read, with every acknowledged value.
- **Counter.** Every node answers its last read, with the sum of the confirmed additions plus some of the unknown ones.
- **Offsets.** A committed offset that a client is told lies between the largest one confirmed before it asked and the largest one requested before the answer.
- **Transactions.** A transaction reads its own writes, and values come from some write. For 6c also no aborted, replaced or circular reads (G1a, G1b, G1c).
- **Partitions.** At least one cut separated two nodes. For nodes that talk to each other, the report counts the messages the cuts dropped.
- **Elle.** A search that ran out of time is reported, not counted as valid.

[`packages/checks`](../packages/checks) also runs each rule against a small history that breaks it.

Three things remain unchecked. Cycles that depend on the order of writes are left to Elle. The timed runs 3d and 3e don't log messages, so replies are not matched there. In stages 2 and 4 nodes never talk to each other, so a partition has nothing to drop.

## Models and proofs

These are three kinds of evidence, and none replaces another. A Maelstrom history shows one real run. A model check covers every interleaving, but of a small model. A proof covers all inputs, but only of the function it is about.

**Counter, model checked.** [`proofs/Counter.tla`](../proofs/Counter.tla) models adding to `seq-kv` while requests and replies are lost or late. It needs [TLA+ tools](https://github.com/tlaplus/tlaplus/releases) 1.8.0:

```sh
cd proofs
java -cp tla2tools.jar tlc2.TLC -config CounterShared.cfg Counter.tla
java -cp tla2tools.jar tlc2.TLC -config CounterOwned.cfg Counter.tla
java -cp tla2tools.jar tlc2.TLC -config CounterOwnedDeep.cfg Counter.tla
```

The first one is meant to fail. With one shared total, TLC finds a sequence of 13 states that ends with an addition counted twice. The other two use a subtotal per node and find nothing in 217,156 and 98,001 states. The bounds are two nodes and the few additions and calls set in each file. The laws `counter/a_swap_with_a_lost_reply_counts_twice_unless_each_node_owns_a_subtotal` and `counter/a_swap_that_arrives_late_cannot_undo_a_newer_one` run the same two situations through the real node code.

**Transactions, proved.** [`proofs/VersionProofs.lean`](../proofs/VersionProofs.lean) proves that nodes that receive the same writes in any order, with any repeats, keep the same one. `Version.lean` is generated from the function the nodes run, [`version.newer`](../packages/glomers/version.hirsel):

```sh
"$HIRSEL" lean extract glomers@0/version --inputs proofs/extract.json -o proofs/Version.lean -- newer
cd proofs && lake build
```

It assumes that a version names one write. Keeping the newer of two writes is modelled by hand from `install` in [`txn.hirsel`](../packages/glomers/txn.hirsel). The proof says nothing about delivery. The law `txn/one_of_two_opposed_transactions_wins_every_key` runs the same rule in the simulator.

## Profile a node

`tools/load` prints input for one node, so it can be profiled without Maelstrom:

```sh
"$HIRSEL" run tools/load -- broadcast 20000 > load.jsonl
"$HIRSEL" prof run nodes/broadcast_batched --release --out cpu.hprof < load.jsonl
"$HIRSEL" prof top cpu.hprof --by inclusive
```

Add `--mem` for allocations, with about 4,000 operations, and read the result with `prof peak-mem`. Never profile during a scored run.

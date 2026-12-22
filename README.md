# Gossip Glomers in Hirsel

[Fly.io](https://fly.io/dist-sys/) and [Kyle Kingsbury](https://aphyr.com/about) created **Gossip Glomers**, a series of distributed systems challenges. [Ben Johnson’s introduction](https://fly.io/blog/gossip-glomers/) explains why they built it. Try the originals first if you want to solve them yourself.

This is an independent Hirsel implementation of all 14 stages. It uses [Maelstrom](https://github.com/jepsen-io/maelstrom), built on [Jepsen](https://jepsen.io/), as the external test harness. Credit for Maelstrom goes to Kyle Kingsbury, Kit Patella, Jepsen, LLC and the project’s contributors. See its [license and copyright notice](https://github.com/jepsen-io/maelstrom/blob/v0.2.4/README.md#license) and [our notices](NOTICES.md).

Each algorithm is written once and runs in three places:

- **As real processes** that Maelstrom starts, loads, partitions and judges.
- **In a simulator** that replays a seed exactly. When a message gets lost, you can read every decision that followed and see which property failed.
- **In a page** with a tab for each challenge. It runs the real node programs, shows their messages as they travel and sets a protocol that fails next to the one that repairs it. A separate tab simulates 25-node clusters that you can rewind.

## Where to go

- [The guide](docs/guide.md) covers setup, running the stages, replaying a seed and opening the page. It then explains each family: the simplest approach, how it fails, the repair and what the repair costs.
- [The evidence](docs/evidence.md) lists what was run, on which revision and machine, and what came out.
- [SPEC.md](SPEC.md) is the plan this follows.

## What is here

| Path | Contents |
| --- | --- |
| `packages/maelstrom` | The wire protocol. No challenge rules and no input or output. |
| `packages/maelstrom_stdio`, `packages/maelstrom_sim` | Run a program as a process, or as a simulated cluster. |
| `packages/glomers` | The solutions. |
| `packages/checks` | Rules for histories that are stricter than Maelstrom's checkers. |
| `packages/live` | What the page and its server tell each other. |
| `nodes` | One executable per solution, including some that are too weak on purpose. |
| `laws` | Simulator tests. |
| `playground` | The page. `tools/live` serves it and runs its nodes. |
| `proofs` | A TLA+ model and Lean proofs. |
| `tools` | Setup, the stage runner, replay and profiling input. |

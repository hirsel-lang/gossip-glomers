# Gossip Glomers in Hirsel

[Fly.io](https://fly.io/dist-sys/) and [Kyle Kingsbury](https://aphyr.com/about) created **Gossip Glomers**, a series of distributed systems challenges. [Ben Johnson’s introduction](https://fly.io/blog/gossip-glomers/) explains why they built it. Try the originals first if you want to solve them yourself.

This is an independent Hirsel implementation. It uses [Maelstrom](https://github.com/jepsen-io/maelstrom), built on [Jepsen](https://jepsen.io/), as the external test harness. Credit for Maelstrom goes to Kyle Kingsbury, Kit Patella, Jepsen, LLC and the project’s contributors. See its [license and copyright notice](https://github.com/jepsen-io/maelstrom/blob/v0.2.4/README.md#license).

The aim is to run the same protocol as a real Maelstrom node and in a deterministic Hirsel simulation. When a message gets lost, you should be able to replay the decisions that followed and see which property held or failed.

The [implementation and verification plan](SPEC.md) covers all 14 stages. Work is underway. No challenge results have been claimed yet.

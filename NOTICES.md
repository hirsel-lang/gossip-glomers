# Notices

## The challenges

Gossip Glomers was created by [Fly.io](https://fly.io/dist-sys/) and [Kyle Kingsbury](https://aphyr.com/about), and introduced by [Ben Johnson](https://fly.io/blog/gossip-glomers/). The challenge texts belong to their authors and are not copied here. The solutions in this repository are original and are not endorsed by them.

## Maelstrom

[Maelstrom](https://github.com/jepsen-io/maelstrom) runs and checks the nodes. It is not part of this repository.

> Copyright © 2017, 2020--2022 Kyle Kingsbury, Kit Patella, & Jepsen, LLC
>
> Distributed under the Eclipse Public License either version 1.0 or (at your option) any later version.

It is built on [Jepsen](https://github.com/jepsen-io/jepsen) and checks transactions with [Elle](https://github.com/jepsen-io/elle), by Kyle Kingsbury and Peter Alvaro. The rules in `packages/checks` were written for this repository. They follow Maelstrom's [workload documentation](https://github.com/jepsen-io/maelstrom/blob/v0.2.4/doc/workloads.md) and the anomaly names of Adya, Liskov and O'Neil that Elle uses.

## Fonts

The playground includes Liberation Sans as `playground/fonts/text.ttf` and `playground/fonts/bold.ttf`.

> Digitized data copyright (c) 2010 Google Corporation with Reserved Font Arimo, Tinos and Cousine.
> Copyright (c) 2012 Red Hat, Inc. with Reserved Font Name Liberation.

They are licensed under the SIL Open Font License 1.1. The full text is in [`playground/fonts/LICENSE`](playground/fonts/LICENSE).

# Dirty Santa on Arrakis

A phone game master for a Dune-themed Dirty Santa gift exchange, with a big board for the TV.

- Phone: https://kingbob6272.github.io/dune-santa/
- TV: https://kingbob6272.github.io/dune-santa/tv

Open the TV address on the TV, then type the five-letter code it shows into the phone (Menu, TV screen).

Everything is in `index.html`, with no build step; `manifest.json` and `icons` only let phones install it. The game is saved only on the phone. The phone and TV connect
directly to each other with WebRTC; the public PeerJS server only introduces them.

A fan-made party game, not affiliated with the owners of Dune.

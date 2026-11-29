# StationTile

A big tappable ingredient or tool tile on a minigame's station row. The prep table and the coffee bar both use it.

- **States:**
  - **Waiting:** dimmed to 55%.
  - **Current:** a pulsing `accent` ring. Only one tile is current at a time.
  - **Done:** a lime check badge in the top-right corner.
- **Content:** a round icon disc in the ingredient colour (`sauce`, `cheese`, `pepperoni`, `basil`, `crust`) with a display-face label underneath.
- **Tapping:**
  - Tapping the current tile applies that step and plays a squish or pour sound.
  - Tapping the wrong tile shakes it and costs points, but never ends the game.
- **Size:** 104×118 at 1080p, with a `space-6` gap between tiles. On phones the row wraps to two lines.

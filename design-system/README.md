# Pizza Tycoon

The look of Pizza Tycoon on Roblox: chunky cartoon UI with thick dark outlines, solid drop shadows, and a palette taken from the pizza itself (crust, sauce, cheese and basil).

The structure follows the 8-token style schema used by the `izzyfrm/roblox-ai` reference library. Every style there defines the same tokens: `bg`, `bg2`, `panel`, `panel2`, `stroke`, `accent`, `accent2` and `text` (here called `ink`). Each also has four button states: Normal, Hover, Pressed and Locked. The values here come from the game's own UI script (`StarterPlayerScripts.UI`) rather than from any one reference style. That makes this the Pizza Tycoon theme of that schema.

## Content fundamentals

- **Voice:** a friendly pizzeria owner. Keep lines short, shouty and positive: "PERFECT!", "+$120 TIP", "Order up!".
- **Case:** button and title text is ALL CAPS in the display face. Body text is sentence case.
- **Numbers:** abbreviate money (`$1.25M`, `$340K`) and always prefix it with `$`. Robux prices read `R$ 49`.
- **Emoji:** use them only as a leading icon on menu buttons (`🐾 Pets`, `🔄 Rebirth`), never inside sentences.

## Visual foundations

- **Outline everything.** Every panel, button, tile and progress bar has a `stroke` border (`stroke-w`, 4px; UIStroke Thickness 3 in-game). White display text gets a `text-stroke-w` outline in `stroke`.
- **Solid drops, not blurs.** Buttons and tiles sit on a `drop` shadow, a solid offset in `stroke` with no blur. Pressing a button removes the drop and moves it down 4px.
- **Button states:**
  - Normal = `accent` (lime) or `accent2` (yellow).
  - Hover = scale up to 1.06.
  - Pressed = `panel2`.
  - Locked = `locked` grey.
- **Panels:**
  - Each panel has a glossy title bar in one of the `header-*` colours. The panel body uses `panel` (dark in-game, cream in menus and minigames).
  - The panel body carries a faint pattern tile: polka dots for the Shop, checker for Quests, pizza dots for the Inventory, gingham for Staff, and a grid everywhere else.
  - The close button is a red `danger` square X in the top-right corner of the title bar.
- **Radii:** `radius-md` for buttons and tiles, `radius-lg` for panels. Nothing is square, and nothing is a full pill except price tags.
- **Backdrops:** a vertical gradient from `bg` to `bg2`.

## Minigame screens (prep table, coffee bar)

Minigames are full-screen and follow the coffee bar's pattern:

- **Ticket.** An order ticket (`panel` with a dashed edge) sits top-left. It shows what the customer wants as icons, never as paragraphs.
- **Work surface.** A cream `panel` table in the middle. The item being made sits centre stage, big.
- **Stations.** A row of `StationTile`s, one per ingredient or tool. Tapping a tile applies that step. The tile for the current step pulses with an `accent` ring, and finished steps get a check.
- **Step strip.** A row of dots under the ticket that light up in order.
- **Result.** A score pop in `title-xl`. Show 1–3 stars in `accent2`, and the tip in `money`.

Ingredient colours (`sauce`, `cheese`, `crust`, `pepperoni`, `basil`) are only for food art, never for UI chrome.

## Iconography

- Painted icons live in `ReplicatedStorage.GameArt` (`Art.icons.*`). Emoji are the fallback.
- Icons sit inside a round `panel2` disc with a `stroke` ring.
- Never use AI-generated art.

## Type

- **Display:** Luckiest Guy (`Enum.Font.LuckiestGuy` in Roblox).
- **Body:** Fredoka (`Enum.Font.FredokaOne` in Roblox), or GothamBold where Fredoka is unavailable.

# Panel

A pop-up window with a glossy coloured title bar, a red X and a patterned body. It is built by `makePanel(title, width, contentHeight, headerColor, maxHeight)`.

- **Header colour:** pick one per feature from the `header-*` tokens (Shop green, Quests blue, Rebirth purple, Staff orange, Inventory pink, Settings slate). Never mix two on one panel.
- **Body:**
  - The body is `panel`. Use the dark theme in the HUD and the light theme in minigames.
  - Add a faint pattern tile from `PANEL_PATTERNS`, tinted with the header colour at alpha 0.8–0.9.
- **Sections:** separate them with "-- NAME --" headers in the `section` style.
- **Close:** the X is always top-right, in `danger`, at least 40px.
- **Scrolling:** long panels scroll inside the body. The title bar stays fixed.

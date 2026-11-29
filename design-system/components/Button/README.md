# Button

The chunky outlined button used for every action in Pizza Tycoon.

- **Primary:**
  - `accent` fill with a white display label outlined in `stroke`.
  - Use it for the one main action on a screen: SERVE, BUY, HATCH.
- **Secondary:**
  - `accent2` fill with an `ink` label.
  - Use it for prices and second actions.
- **Pressed:**
  - `panel2` fill.
  - The `drop` collapses to 1px and the button moves down 4px.
- **Locked:**
  - `locked` fill.
  - Put a lock icon before the price.
- **Hover:** scale up to 1.06 with a TweenService tween of about 0.08 s, and play the `hoverPop` sound.
- **Size:** minimum touch size is 44×44 at 1080p, and the UI scale keeps it at that size on phones.
- **Roblox build:**
  - TextButton with a UICorner using `radius-md` and a UIStroke of Thickness 3 in `stroke`, with ApplyStrokeMode set to Border.
  - A second UIStroke with ApplyStrokeMode Contextual outlines the label.
  - For the drop, place a darker Frame behind the button and offset it 5px down.

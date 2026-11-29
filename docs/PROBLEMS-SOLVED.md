# Problems solved

Bugs, design challenges and process problems from building Pizza Tycoon, and how each one was fixed.

## Debugging

### Door opened opposite way and customers were in the way
- **Problem:** Player opened the main door, door opened reverse way instead of hinge way, customers also during spawning caused issues
- **Cause:** During code, code caused main door to swing open with handle opposite end, customers had collisions
- **Fix:** Changed door handle to match the door swing and made customers transparent.
- **Takeaway:** Don't have so many things in the way during a stationary game.


### The buy button vanished after a rebirth
- **Problem:** After a player rebirthed, the next upgrade pad never appeared, so they couldn't buy anything.
- **Cause:** The reset code still held a reference to a sign that had already been deleted. Using it threw an error, which stopped the next pad from spawning.
- **Fix:** Checked that objects still exist before touching them, cleared every per-plot reference on reset, and wrapped the purchase step in error handling so one failure can't block the next pad.
- **Takeaway:** Stale references after a reset are an easy bug to miss.

### Chef bots twisted and fell over
- **Problem:** The computer-controlled chefs slowly bent into impossible poses during matches.
- **Cause:** Throw-animation offsets were layered on each frame, and the code took them back off only when a joint was "unchanged". That check compared decimal numbers for exact equality, and tiny rounding differences broke it, so the offsets piled up.
- **Fix:** Compared positions and angles within a small tolerance instead of exactly.
- **Takeaway:** Never compare floating-point values for exact equality.

### Pet previews showed as blank squares
- **Problem:** The Shop's egg cards showed empty tiles instead of the pets inside.
- **Cause:** The previews were built when the game started, before the 3D pet models had finished loading.
- **Fix:** The previews are now built the first time the Shop opens.
- **Takeaway:** Load-order and timing bugs.

### Egg preview was framed wrong
- **Problem:** The egg sat off-center in its preview window.
- **Cause:** The model's pivot point was its pedestal, not the egg.
- **Fix:** Moved the pivot to the egg's center.

### Parked cars clipped into each other
- **Problem:** Cars on the street overlapped and looked broken.
- **Cause:** They were placed at random spots with no collision checks.
- **Fix:** Removed the random car generator.

## Security and architecture

### Stopping cheaters
- **Problem:** In an online game, a player can modify their own copy of the game, so anything the client reports can be faked.
- **Fix:** The server decides every outcome:
  - it simulates every thrown pie and decides every hit
  - it times the cooking minigame itself
  - it rate-limits player input
- **Takeaway:** Never trust the client.

### A script hit the language's 200-variable limit
- **Problem:** The main interface script grew past Luau's limit of 200 local variables per function and stopped compiling.
- **Fix:** Restructured it by grouping related values into tables and scoped blocks.
- **Takeaway:** Working within platform constraints.

## Data and user experience

### New players quit early
- **Problem:** Onboarding funnel analytics showed many new players leaving before their first rebirth.
- **Fix:**
  - made the first session faster: cheaper first upgrades, a free first hire, milestone bonuses
  - added a guided tutorial
  - tracked more detailed funnel steps to measure the effect
- **Takeaway:** Data-driven decisions.

### Players found the sounds annoying
- **Problem:** Feedback said the hover pops, click sounds and upgrade fanfare were irritating.
- **Fix:** Removed them and kept one soft coin sound for purchases.
- **Takeaway:** Acting on user feedback.

### Supporting every device
- **Problem:** Players are on PC, phones and consoles, and some minigames only worked well with a keyboard.
- **Fix:** Added touch, controller and keyboard input everywhere, and redesigned the final clash minigame as a single button:
  - Space or click on PC
  - tap on phones
  - A or R2 on controllers
- Also added performance settings for low-end phones.

### Lighting looked flat and too bright
- **Problem:** Glow and exposure washed out the scene.
- **Fix:** Tuned bloom, exposure, shadows and color grading into a warmer look.

### Complaints about gameplay being boring
-**Problem** No minigames, no interactive things.
-**Fix** Added Pie Dodge(Dodgeball minigame), interactive cooking and cleaning stations and barista bar inspired off of Good Coffee, Great Coffee.

## Tooling and process

### Hand-modeling every asset was slow
- **Fix:** Wrote Python scripts that build, render and export 3D models in Blender (see [`blender/`](../blender)). Models are regenerated from code instead of being remade by hand.

### Menus looked inconsistent
- **Fix:** Built a design system (colors, fonts, spacing, components; see [`design-system/`](../design-system)) and applied it across every menu.

### Risky large edits
- **Fix:** Backed up scripts before every major change, so any change could be rolled back.
- **Takeaway:** Change management.

### Publishing the code safely
- **Problem:** Scripts and image files contained personal file paths.
- **Fix:** Removed them from the code and from metadata hidden inside the images before publishing, and committed with a private email address.
- **Takeaway:** Data privacy.

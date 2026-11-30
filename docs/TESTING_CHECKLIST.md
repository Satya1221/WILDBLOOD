# Validation status

## Automated checks
- GitLab CI execution was previously blocked by the account identity-verification requirement.
- Godot 4 executable is not available in the current editing environment; no project import, parser, or runtime test is claimed for this commit.

## M2.1 manual runtime checklist
- [ ] Open the project in Godot 4 and run scenes/main.tscn.
- [ ] Confirm that the Player has an Inventory child and the pack HUD shows initial counts.
- [ ] Walk toward a visible resource pickup and aim the center reticle at it.
- [ ] Confirm the interaction prompt appears and E collects the resource.
- [ ] Confirm inventory counts update immediately and the pickup disappears.
- [ ] Confirm a depleted pickup respawns after its configured delay.
- [ ] Fill an item stack to its limit and confirm an additional pickup is rejected with feedback.
- [ ] On Android, confirm the GATHER touch button appears when a resource is targeted.
- [ ] Press F5, close and relaunch; verify player position, health, stamina, hydration, inventory, time and weather restore.
- [ ] Walk across chunk boundaries and check that resource nodes load/unload with their terrain chunk.

- [ ] Open the crafting panel with C (or the mobile CRAFT button).
- [ ] Gather resources and craft a Stone Knife, Herbal Wrap and Campfire Kit.
- [ ] Confirm insufficient materials and full output stacks reject crafting without consuming ingredients.
- [ ] Confirm crafted items remain after save and relaunch.

## Existing systems
- [ ] Parse scripts in Godot 4.
- [ ] Verify wildlife AI, scan/research, map and quality profiles in runtime.
- [ ] Test low, balanced and high graphics profiles on target hardware.

## M2.3 crafted item utility
- [ ] Craft a Stone Knife and confirm fiber pickups grant one additional fiber.
- [ ] Take damage, use a Herbal Wrap with Q (or the mobile USE WRAP button), and confirm it restores up to 35 health while consuming one wrap.
- [ ] Confirm a wrap is not consumed when health is already full.
- [ ] Craft a Campfire Kit and place it on level terrain with F (or the mobile PLACE FIRE button).
- [ ] Confirm the campfire has a visible low-cost flame and warm local light.
- [ ] Aim at the campfire and press E; confirm stamina, health and hydration recover once per rest cooldown.
- [ ] Save and relaunch; confirm placed campfires are restored at their saved positions.

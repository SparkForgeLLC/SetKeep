# Release checks

Use expendable items. Record the client build, addon versions, layout, result and any Lua error for every run.

1. Start with Blizzard bags only. Open SetKeep from the minimap, close via X and verify gameplay resumes. Repeat through /setkeep settings. Verify another settings page and Escape still work normally.
2. Repeat the following checks separately with Bagnon and its dependencies, then Baganator and its dependencies. Try Baganator single and category layouts. Restart between configurations.
3. Open the active character’s bags. Run /setkeep. Confirm the addon reports occupied live slots. Compare the visible lock count against your saved sets and manual locks.
4. Lock a cheap item with Alt-left-click. Sort, move it, close and reopen bags, then reload. Check the old slot clears and the lock follows the item. Check a duplicate and a normal unprotected item.
5. At a vendor, confirm red KEEP and a blocked ordinary click. Verify an unmarked item sells. Check individual repairs and Repair All. Confirm KEEP returns after leaving repair mode.
6. Ctrl-right-click the cheap item. Cancel once. Approve once and let it time out. Approve again and move the item or close the merchant. Confirm the override cancels. Finally test a deliberate sale and check Buyback.
7. View a cached character. Confirm no active-character locks or sale controls appear. Switch back, then verify markers again. Check bank and guild views for misplaced backpack controls.
8. If an integration reports zero occupied slots with a populated live bag, or a slot shows a stale lock, stop that test and record the layout, screenshot and /setkeep output.

## Before publication

Confirm the listing name and license, add author and project metadata, enable an issue tracker, and capture current screenshots of a lock, a vendor block and the timed override. Update the tested-on statement with actual versions and results. Review the workflow build and verify the install folder. No public upload is configured.

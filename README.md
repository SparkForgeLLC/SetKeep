<img align="right" src="assets/SetKeep-icon-256.webp" width="96" alt="SetKeep shield">

# SetKeep

**0.4.0 alpha · WoW Forever**

SetKeep marks gear saved in Equipment Manager and items you lock yourself. It intercepts direct vendor clicks on marked bag slots. WoW Forever interface 16001.

## Install

For a source checkout, copy `SetKeep.lua` and `SetKeep.toc` into `_forever_/Interface/AddOns/SetKeep/`. For a packaged download, extract the game ZIP into `_forever_/Interface/AddOns`. Check for `SetKeep/SetKeep.toc`. Restart WoW after installing or changing optional dependencies. Use one replacement bag UI at a time.

## Controls

- Alt-left-click an item in your backpack to toggle its manual lock. Every copy with the same item ID is covered for this character. Saved sets and quality rules still apply.
- Ctrl-right-click a protected slot at a vendor. Confirm the item and quantity. Right-click the amber SELL slot within six seconds to complete the sale.
- Click the minimap lock to toggle settings. Drag to move it. Use `/setkeep minimap` to restore it.
- Run `/setkeep settings` for preferences or `/setkeep` with bags open to check coverage.

## Coverage

Blizzard bags are the primary interface. Live backpack support for Bagnon and Baganator is experimental. Verify the gold locks and red KEEP banners with inexpensive items before relying on either integration. During individual repairs, Blizzard handles clicks.

Equipped items, cursor drops, macros, bulk selling and automatic selling can bypass the guard. The spell guard can also block beneficial enchants. Change it in SetKeep settings.

[CurseForge](https://www.curseforge.com/wow/addons/setkeep) | [Testing checklist](TESTING.md) · [Changelog](CHANGELOG.md) · [Report an issue](https://github.com/SparkForgeLLC/SetKeep/issues/new/choose)

## Development

Run `lua5.3 tests/core.lua` and `lua5.3 tests/bags.lua` from the repository root. These simulations use mock game APIs. The packaging workflow builds a preview artifact for manual review.


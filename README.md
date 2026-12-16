![SetKeep • Sell your loot. Keep your gear.](assets/SetKeep-3D-Banner.webp)

<img align="right" src="assets/SetKeep-3D-256.webp" width="72" alt="Gold lock on a teal shield">

# SetKeep

**0.4.0 alpha · WoW Forever · Interface 16001**

SetKeep marks saved equipment and manually locked items with a gold padlock. At a vendor, a red **KEEP** strip blocks ordinary clicks on those slots. You can still repair your gear.

[CurseForge](https://www.curseforge.com/wow/addons/setkeep) · [Install](#install) · [Controls](#controls) · [Coverage](#coverage)

## In game

Select a card for a closer look. The tooltip and vendor views are in-game screenshots. The gold lock and sale timer are illustrations.

| Find your saved gear | Check the equipment set |
| --- | --- |
| [![Gold locks mark protected bag items. Alt-left-click toggles a manual lock.](assets/01-Gold-Lock-Illustration.webp)](assets/SetKeep-Lock-Guide.webp) | [![Item tooltips compare equipped TANK shoulders with protected HEAL shoulders.](assets/02-Tooltip.webp)](assets/screenshots/SetKeep-Tooltip.webp) |
| **Block accidental sales** | **Sell a spare** |
| [![Red KEEP strips block vendor clicks. The amber SELL slot is temporarily unlocked.](assets/03-Vendor.webp)](assets/screenshots/SetKeep-Vendor.webp) | [![After choosing Allow sale, right-click the amber SELL slot within six seconds.](assets/04-Sale-Timer-Illustration.webp)](assets/SetKeep-Sale-Guide.webp) |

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

[Testing checklist](TESTING.md) · [Changelog](CHANGELOG.md) · [Report an issue](https://github.com/SparkForgeLLC/SetKeep/issues/new/choose)

## Development

Run `lua5.3 tests/core.lua` and `lua5.3 tests/bags.lua` from the repository root. These simulations use mock game APIs. The packaging workflow builds a preview artifact for manual review.


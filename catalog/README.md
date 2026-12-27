# Card Atlas

Open [index.html](index.html) in a browser. It works offline and supports search by card name, original character, ability text, and acquisition source; category and exact-source filters; pagination; and filtered CSV export.

- [cards.csv](cards.csv): UTF-8 BOM CSV for Excel, one row per card.
- [cards.json](cards.json): normalized catalog with per-source evidence and notes.
- `raw-game-data.json`: read-only CardData snapshot, 361 distinct IDs/names with original ability text.
- `source-configs.json`: read-only shared-module configuration snapshot used for source mapping.
- `availability.json`: native index membership flags, not proof of current server reward availability.
- `template.html` + `build_catalog.py`: rebuild the HTML/JSON/CSV with `python catalog/build_catalog.py` from the repository root.

## Scope

This snapshot comes from Anime Card Chronicles universe `9844129216`, place build `6879`. The capture timestamp is recorded from the game server clock in `cards.json` and on the page. No account data, webhook URL, credentials, or inventory is included.

The catalog includes every entry in `CardData.CardsById`, including 10 dev/custom cards, 8 combat summons, historic event pools, and Unsealed variants. Skins, border variants, and card images are not included as separate entries. The native `GetEveryCardDefinition()` helper returns fewer cards than `CardsById`, so it is not used as the completeness baseline.

Ability names/descriptions remain in the original English from the game. Source labels and notes are in Vietnamese. Per-card evidence identifies the shared module/table used. Pack display names were cross-checked against `PacksUI_client` and `IndexUI_client`; tower rewards against `TowerShared.towerConfig`.

Current availability is not guaranteed by presence in the client. Expired event dates and the disabled World Boss flag are labeled; 28 Unsealed entries have an explicitly unverified current unlock route. Being present in the native obtainable-name set is an index flag, not a live reward confirmation. Dungeon source mapping does not establish Endless drop eligibility.

## Verification

Verified 361 unique IDs and names, original ability text for every entry, at least one source record per card, exact ability-text CSV roundtrip, and offline browser behavior (name search, category filter, exact raid source, empty results, and pagination). No page JavaScript errors were observed in the tested browser. Sources are client-visible configuration, not server implementation or a guarantee of obtaining a reward.

To refresh: capture fresh CardData and the named shared configurations read-only from the intended client, replace the three snapshot inputs, review changed schemas/source mappings, run the builder, and repeat the checks. The builder does not connect to Roblox or modify the game.

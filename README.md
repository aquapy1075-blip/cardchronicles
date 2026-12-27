# Card Chronicles scripts

## Multi Boss + Gift ESP

Current script version: **1.4**, shown in the window subtitle and Settings.

Open `multi-boss-fluent.luau` in your executor and execute it after the game finishes loading.

- **Boss / Border:** select world bosses and their borders.
- **Event Bosses:** select Yandere Elf, Serial Killer Elf, and Police Chief Elf, with separate borders. Go to Santa's Factory; optional auto walk moves between nearby Elves.
- **Event Bosses → Auto summon + fight Krampus:** with Auto Boss enabled, prioritize filling the furnace and summoning once the furnace and bag contain 5 of each material. Uses normal materials, preserves wildcard parts, and resumes selected Elf farming after the battle. Auto walk reaches the tubes and furnace when you are nearby. Starts disabled until selected.
- Furnace movement follows an outer route around the central tanks before approaching a tube or the summon point.
- **Controls → Auto Boss:** start or stop the selected rotation.
- **Controls → Auto use boss cooldown tickets:** opt-in spending for selected world bosses while Auto Boss is running. Tries ready bosses first; when none is ready, validates cooldown and ticket balance with the server before redeeming one ticket for an eligible boss. Excludes Sealed, event bosses, and unselected bosses. Saves the toggle with account config; defaults OFF. Shows confirmed tickets used this session and last known balance. With ticket use enabled, world bosses wait only 0.6 seconds after a result before checking native fight readiness again. Confirmed redemptions do not keep the failure backoff; unconfirmed redemptions still back off for 30 seconds.
- **Sealed Boss → Auto Sealed Boss / Smart Mode:** Sealed Trial takes priority over world bosses when ready. Smart Mode starts in Challenge, including at newly unlocked borders. After two Challenge losses it farms that border normally; after two normal losses it falls back one border and stays there. Farm cooldown does not block eligible Challenge attempts; any explicit server rejection is respected. Confirmed wins update the local progress display and next-border selection. Histories are saved per account and boss. Use Reset Smart history after improving your team to retry. Hidden Boss automation is not included yet.
- **Controls → Auto hide battle:** hide battle views and the event boss menu while fights continue. While enabled, also suppresses automatic fullscreen at battle starts, including Infinite floors. Turning it off stops forced hiding and does not open the current hidden battle. The game's Hide choice is remembered per slot across new fights and Infinite floors until you manually Show that slot again. Fresh combat in a slot without a Hide choice follows normal game behavior. Unloading does not force a battle open.
- **Controls → Hide rewards:** automatically dismiss reward reveals using the native Close action. Enabled by default, works independently of Auto Boss and Auto hide battle, and saves with the account config.
- **Gift ESP:** filter collectible gift types, with distance labels and tracers.
- **Expedition → Auto claim + repeat:** start an expedition manually once, select allowed weather, then enable. Completed runs wait for any selected weather (empty selection waits indefinitely); disable the weather filter to claim in any weather. After claiming, the same tier restarts using exactly the original five card IDs and borders, including duplicates. Works independently of Auto Boss. Original teams are saved per account before claim and retained across retries/re-execution until a replacement is confirmed. Missing cards or occupied slots pause the restart rather than substituting cards. No skip items are used. Settings auto-save.
- Expedition status shows each slot's live HH:MM:SS countdown, server-ready state, weather wait, and sync age even with automation off. A local countdown reaching zero never triggers a claim without fresh server-ready confirmation. Claim/repeat counters advance only after server state confirms the original run is gone or the matching replacement exists, respectively.
- **Infinite → Auto end Infinite:** shows current weather and live Infinite floor per slot, even when battle views are hidden. Enable, select weather(s), and set Minimum floor to end (default 100). Ends only an active Infinite slot when weather matches and its current floor is at least the minimum, using the native End request. Empty weather selection never ends a run. Starts disabled, saves all choices with account config, and does not restart Infinite. Boss, Tower, and Dungeon slots are excluded.
- **Infinite → Weather tools:** sort the weather lists by rarity tier, Luck multiplier, Luck bonus, or Border bonus, highest first. Rarity tiers follow the game's weather store; they are not exact spawn probabilities. Buffs are learned from server weather payloads and cached per account. Unobserved buffs remain explicitly unknown. Limited events are separate from weather.
- **Infinite → Weather webhook:** enter an HTTPS Discord-compatible webhook URL, select weather to report, then enable. Each notification includes an `@everyone` ping (subject to Discord permissions and member notification settings). Sends once per selected weather occurrence, including the active occurrence when enabled or restored from config. Includes observed buffs, remaining time, player name, and server ID. Status distinguishes disabled, missing URL, waiting for selected weather, sending, delivered, and HTTP errors. Handles transient HTTP failures with up to three attempts and stops queued sends when disabled/unloaded, settings change, or weather changes/expires. Only successful requests count as delivered; toggle webhook or edit settings to retry a failed occurrence. The URL is saved only in the local account config; the repository contains no webhook URL. No outbound test is sent automatically.
- **Settings → Server hop:** manually find another public server of the current place, starting with less populated servers. Skips the current instance, full servers, and previously attempted destinations in this script session; scans up to five pages. Saves the account config before requesting teleport and shows search/HTTP/teleport failures. Execute the loader again after joining; no automatic script execution is queued.
- **Settings:** theme, transparency, menu shortcut, and account-specific configs.
- **Settings → Anti-AFK:** enabled by default, saves per account, and works independently of Auto Boss. Blocks this game's AFK rejoin packet (its GameClient requests rejoin after 18 idle minutes) and sends input every 60 seconds plus on idle. Uses native mouse input while focused and VirtualUser down/up in the background. Status shows input attempts and blocked AFK rejoin requests. Turning it off or unloading restores the packet; shutdowns and other teleports are unaffected. Background Roblox idle prevention still depends on executor VirtualUser support.
- Settings save automatically after changes, including both weather multi-selects and Auto Boss ON/OFF. Re-executing restores the latest saved state. Config loading applies weather sorting before weather selections and restores Auto Boss last.
- Default menu shortcut: **Right Ctrl**.

The event fight interval defaults to 0.6 seconds and can be adjusted in Event Bosses. Server cooldowns, unlocks, proximity requirements, and battle slots still apply.

## Footprints quest guide

Execute `footprints-guide.luau` for a yellow tracer, marker, and distance label pointing to the Footprints quest entrance at the snow globe stairs. The marker clears when the trail starts. Re-executing replaces the previous guide.

## Standalone Gift ESP

`christmas-gift-esp.luau` is the separate Gift ESP script. Use the integrated version above when running Multi Boss.

The integrated script loads Fluent and its SaveManager from the upstream GitHub repository at runtime.

## Card catalog

[Card Atlas](catalog/index.html) contains 361 client card definitions with original abilities and acquisition sources. Open locally for offline search/filtering, or use the [CSV](catalog/cards.csv). Includes historic events, dev cards and combat summons with availability notes; 28 Unsealed routes are explicitly marked as not fully verified. See [catalog documentation](catalog/README.md) for scope and provenance.

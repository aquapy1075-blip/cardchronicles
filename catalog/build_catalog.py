"""Build an offline searchable catalog from a read-only game-data snapshot."""
import csv
import json
import zipfile
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent
raw = json.loads((ROOT / 'raw-game-data.json').read_text(encoding='utf-8'))
cfg = json.loads((ROOT / 'source-configs.json').read_text(encoding='utf-8'))
availability = json.loads((ROOT / 'availability.json').read_text(encoding='utf-8'))
cards = {c['id']: c for c in raw['cards']}
by_name = {c['name']: c for c in cards.values()}
sources = {i: [] for i in cards}


def add(i, category, detail, evidence, note='', status='Source cross-checked'):
    if i not in cards:
        raise ValueError(f'Unknown source card ID: {i}')
    entry = dict(category=category, detail=detail, evidence=evidence, note=note, status=status)
    if entry not in sources[i]:
        sources[i].append(entry)


pack_names = {'default': 'Default Pack', 'monochrome': 'Monochrome Pack', 'animeGame': 'Game Pack',
              'tagteam': 'Tag Team Pack', 'villain': 'Villain Pack'}
for key, name in pack_names.items():
    for i in raw['memberships'][key]:
        add(i, 'Pack', name, f'CardData.{key}; PacksUI_client / IndexUI_client')
for weather, pool in cfg['weatherPools'].items():
    for c in pool:
        add(c['id'], 'Weather', f'Weather pool: {weather}', f'CardData.WeatherPools.{weather}',
            'Belongs to this weather pool, not a regular pack.')
maps = {v['id']: v['map'] for v in cfg['AscensionConfig']['STORY_BOSSES']}
for i in raw['memberships']['bossCards']:
    add(i, 'Boss', f"Boss {cards[i]['name']} — {maps.get(i, 'Map not verified')}",
        'CardData.bossCards; AscensionConfig.STORY_BOSSES',
        'Unlocked through boss progression; exact roll/drop behavior follows the in-game system.')
for i in raw['memberships']['hiddenBosses']:
    add(i, 'Hidden Boss', f"Hidden Boss: {cards[i]['name']}", 'CardData.hiddenBosses',
        'Hidden Boss classification confirmed; map location has not been verified for this catalog.')
for key, raid in cfg['RaidConfig']['RAIDS'].items():
    for row in cfg['RaidShopConfig']['CARDS'][key]:
        detail = f"Raid: {raid['displayName']}"
        if row.get('price'):
            detail += f" — Vault, configured price: {row['price']} token"
        else:
            detail += f" — boss {raid['bossCardName']}"
        add(row['cardId'], 'Raid', detail, f'RaidConfig.RAIDS.{key}; RaidShopConfig.CARDS.{key}')
for dungeon in cfg['DungeonConfig']['DUNGEONS']:
    for stage, name in enumerate(dungeon['bosses'], 1):
        add(by_name[name]['id'], 'Dungeon', f"Dungeon: {dungeon['displayName']} — boss stage {stage}: {name}",
            f"DungeonConfig.DUNGEONS.{dungeon['key']}; CardData.DungeonBoss",
            'Dungeon source cross-checked; this does not establish drop eligibility in Endless.')
towers = [('The 25th Night', 'Tower of Beginnings'), ('Golden King', 'Tower of Midas'),
          ('Undefeated Lioness', 'Tower of Scorched Earth'), ('Poseidon', 'Tower of Neptune'),
          ('Machine Herald', 'Tower of Arcane')]
for name, tower in towers:
    add(by_name[name]['id'], 'Tower', f'{tower} — capstone / floor 100', 'TowerShared.towerConfig; CardData.TowerCards')

# Keep event membership as a separate source even when a more specific reward route is found.
for event, pool in cfg['limitedEvents'].items():
    meta = cfg['limitedMeta'].get(event, {})
    label = meta.get('displayName', event)
    expired = bool(meta.get('endUtc') and meta['endUtc'] < raw['serverTime'])
    for c in pool:
        add(c['id'], 'Event', f'Event: {label}', f'CardData.LimitedEvent.{event}',
            'Listed in the event pool; exact acquisition steps have not been verified.' if event not in
            ['SaveChristmas', 'WinterPass', 'WorldBoss', 'BattlepassS1', 'BattlepassS2'] else
            'See additional source details below where available.',
            'Event past its configured end date' if expired else 'Event pool; availability follows the game schedule')
for season_key, season in cfg['BattlepassConfig']['Seasons'].items():
    for tier, reward in season.get('rewardOverrides', {}).items():
        for track in ['free', 'prem']:
            for item in reward.get(track, []):
                if item[0] == 'card' and item[1] in by_name:
                    expired = season.get('endUtc', float('inf')) < raw['serverTime']
                    add(by_name[item[1]]['id'], 'Battlepass',
                        f"Battlepass: {season['displayName']} ({season_key}) — tier {tier}, {track}",
                        f'BattlepassConfig.Seasons.{season_key}.rewardOverrides.{tier}',
                        status='Season past its configured end date' if expired else 'Source cross-checked')
for key, season in cfg['WinterPassConfig']['Seasons'].items():
    for tier, reward in enumerate(season['tiers'], 1):
        for track in ['free', 'prem']:
            for item in reward.get(track, []):
                if item[0] == 'card':
                    add(by_name[item[1]]['id'], 'Battlepass', f"{season['displayName']} — tier {tier}, {track}",
                        f'WinterPassConfig.Seasons.{key}.tiers[{tier}]')
for key, event in cfg['WorldBossConfig']['Events'].items():
    i = event.get('rewardCardId')
    if i in cards:
        add(i, 'World Boss', f"World Boss event: {event['bossCardName']} ({key})",
            f'WorldBossConfig.Events.{key}.rewardCardId',
            'WorldBossConfig.Disabled = true in this snapshot; do not treat this as an active source.', 'World Boss disabled')
factory = cfg['SaveChristmasConfig']['FACTORY']
for elf in factory['ELVES']:
    add(by_name[elf['card']]['id'], 'Event Boss', f"Save Christmas — Santa's Factory — {elf['name']}",
        'SaveChristmasConfig.FACTORY.ELVES', 'Elf card reward; unlockPct and pity are defined in the configuration.')
for field in ['card', 'secretCard']:
    name = factory['KRAMPUS'][field]
    add(by_name[name]['id'], 'Event Boss', f"Save Christmas — Santa's Factory — Krampus summon / {field}",
        f'SaveChristmasConfig.FACTORY.KRAMPUS.{field}')
for entry in cfg['UnsealedTrialConfig']['BOSS_UNLOCK_ENTRIES']:
    base = cards[entry['baseId']]
    add(entry['unsealedId'], 'Unsealed', f"Unsealed unlock — boss {base['name']}",
        'UnsealedTrialConfig.BOSS_UNLOCK_ENTRIES; UnsealedCards.Owns/Roll',
        'After the Unsealed entitlement is unlocked, UnsealedCards.Roll can convert base copies into Unsealed copies. Rarity is not a boss drop rate.')
trial_ids = set()
for entry in cfg['UnsealedTrialConfig']['TRIAL_ENTRIES']:
    trial_ids.add(entry['unsealedId'])
    add(entry['unsealedId'], 'Unsealed', f"Sealed / Unsealed Trial — {entry['displayName']}",
        'UnsealedTrialConfig.TRIAL_ENTRIES',
        "Unlocks the base card's Unsealed entitlement. Base and Unsealed cards are listed separately.")
for i in raw['memberships']['unsealedSeries']:
    if not sources[i]:
        base = cards.get(cards[i].get('sealedId'), {})
        retired = cfg['UnsealedTrialConfig']['RETIRED_UNSEALED_IDS'].get(str(i), False)
        add(i, 'Unsealed', f"Unsealed variant — {base.get('name', 'unknown base')}",
            'CardData.unsealedSeries; UnsealedTrialConfig.ALL_SKIN_UNLOCK_ENTRIES / RETIRED_UNSEALED_IDS',
            ('Removed from the current Sealed Trial rotation. ' if retired else '') +
            'Defined in the Unsealed/skin unlock tables; the current route for a new unlock is not verified.', 'Current unlock route needs verification')
for i in raw['memberships']['TutorialStarters']:
    add(i, 'Tutorial', 'Tutorial starter', 'CardData.TutorialStarters')
for i in raw['memberships']['devCards']:
    add(i, 'Dev / Custom', 'Dev / custom card — not treated as a regular farmable card', 'CardData.devCards',
        status='Dev / custom')
for i in raw['memberships']['summons']:
    add(i, 'Ability summon', 'Combat summon — not treated as a regular collectible card',
        'CardData.summons', status='Combat summon')

result = []
for i, c in sorted(cards.items(), key=lambda pair: pair[1]['name'].casefold()):
    assert c.get('abilityDesc'), c['name']
    assert sources[i], f"No source: {c['name']}"
    result.append({**c, 'sources': sources[i], 'listedObtainableByClient': bool(availability['obtainable'].get(c['name'])),
                   'listedInNativeEveryCardDefinition': i in availability['every']})
metadata = {'game': 'Anime Card Chronicles', 'universeId': 9844129216, 'placeVersion': raw['version'],
            'capturedAtUtc': datetime.fromtimestamp(raw['serverTime'], timezone.utc).isoformat(),
            'count': len(result), 'uniqueNames': len(by_name),
            'notes': ['Ability text is preserved verbatim from CardData, in English.',
                      'Snapshot of client-visible definitions; not proof that all cards are currently obtainable.',
                      'Includes dev/custom, combat summons, old event cards and Unsealed variants. Skins/borders are not separate cards.',
                      'Native obtainable-name membership is an index flag, not a guarantee of server reward availability.']}
(ROOT / 'cards.json').write_text(json.dumps({'metadata': metadata, 'cards': result}, ensure_ascii=False, indent=2), encoding='utf-8')
with (ROOT / 'cards.csv').open('w', encoding='utf-8-sig', newline='') as f:
    fields = ['ID', 'Card', 'Character', 'Type', 'Ability', 'Ability description', 'Source category', 'Source details', 'Source status', 'Notes', 'Evidence']
    writer = csv.DictWriter(f, fieldnames=fields)
    writer.writeheader()
    for c in result:
        writer.writerow(dict(zip(fields, [c['id'], c['name'], c.get('realName', ''), c.get('type', ''),
            c.get('abilityName', ''), c['abilityDesc'], ' / '.join(sorted({s['category'] for s in c['sources']})),
            '\n'.join(s['detail'] for s in c['sources']), '\n'.join(dict.fromkeys(s['status'] for s in c['sources'])),
            '\n'.join(dict.fromkeys(s['note'] for s in c['sources'] if s['note'])), '\n'.join(s['evidence'] for s in c['sources'])])))
template = (ROOT / 'template.html').read_text(encoding='utf-8')
payload = json.dumps({'metadata': metadata, 'cards': result}, ensure_ascii=False).replace('<', '\\u003c')
(ROOT / 'index.html').write_text(template.replace('__CATALOG_DATA__', payload), encoding='utf-8')
with zipfile.ZipFile(ROOT / 'card-atlas.zip', 'w', zipfile.ZIP_DEFLATED) as archive:
    for name in ['index.html', 'cards.csv', 'cards.json', 'README.md']:
        archive.write(ROOT / name, arcname='Card Atlas/' + name)
print(json.dumps({'cards': len(result), 'categories': Counter(s['category'] for c in result for s in c['sources']),
                  'uncertainRoutes': sum(any(s['status'] == 'Current unlock route needs verification' for s in c['sources']) for c in result)}, ensure_ascii=False))

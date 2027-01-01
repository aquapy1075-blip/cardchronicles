"""Keep the standalone script's embedded modules equal to their testable sources."""
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[1]
target = root / 'multi-boss-fluent.luau'
text = target.read_text(encoding='utf-8')
for name in ['EVENT CYCLE', 'ELF NAVIGATION', 'GIFT PICKUP', 'RECONNECT', 'IDLE GUARD', 'KAMIO MINT', 'DUNGEON POLICY', 'DUNGEON VISIBILITY', 'DUNGEON RUNTIME', 'CONFIG TRANSFER', 'INFINITE END', 'WEATHER STATE', 'INFINITE WEATHER', 'INFINITE HISTORY', 'TOURNAMENT POLICY', 'TOURNAMENT RUNTIME']:
    start = f'-- BEGIN {name}\n'
    end = f'-- END {name}'
    source = (root / (name.lower().replace(' ', '-') + '.luau')).read_text(encoding='utf-8').rstrip() + '\n'
    before, rest = text.split(start, 1)
    old, after = rest.split(end, 1)
    if '--check' in sys.argv:
        assert old == source, f'Embedded {name.lower()} is out of date'
    else:
        text = before + start + source + end + after
if '--check' in sys.argv:
    print('PASS: embedded modules match sources')
else:
    target.write_text(text, encoding='utf-8')

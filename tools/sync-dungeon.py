"""Keep the standalone executor script's dungeon policy equal to its testable source."""
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[1]
target = root / 'multi-boss-fluent.luau'
text = target.read_text(encoding='utf-8')
for name in ['POLICY', 'RUNTIME']:
    start = f'-- BEGIN DUNGEON {name}\n'
    end = f'-- END DUNGEON {name}'
    source = (root / f'dungeon-{name.lower()}.luau').read_text(encoding='utf-8').rstrip() + '\n'
    before, rest = text.split(start, 1)
    old, after = rest.split(end, 1)
    if '--check' in sys.argv:
        assert old == source, f'Embedded dungeon {name.lower()} is out of date'
    else:
        text = before + start + source + end + after
if '--check' in sys.argv:
    print('PASS: embedded dungeon policy and runtime match sources')
else:
    target.write_text(text, encoding='utf-8')

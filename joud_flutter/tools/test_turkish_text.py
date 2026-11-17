"""turkish_text.py için testler (ortak vakalar: normalize_cases.json).

Çalıştırma:
    python tools/test_turkish_text.py
"""

import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from turkish_text import extract_brand, normalize  # noqa: E402


def main() -> int:
    cases = json.loads((HERE / "normalize_cases.json").read_text(encoding="utf-8"))
    failures = 0
    total = 0
    for fn_name, fn in (("normalize", normalize), ("extract_brand", extract_brand)):
        for given, expected in cases[fn_name]:
            total += 1
            got = fn(given)
            if got != expected:
                failures += 1
                print(f"HATA {fn_name}({given!r}): beklenen {expected!r}, gelen {got!r}")
    print(f"{total - failures}/{total} test geçti.")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())

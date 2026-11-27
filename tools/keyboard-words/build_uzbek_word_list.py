#!/usr/bin/env python3
"""Build words_uz.txt, the Uzbek (Latin) list for the keyboard word suggestions.

wordfreq has no Uzbek data, so the ranking is counted here from the Leipzig
Corpora Collection file uzb_community_2017 (Uzbek Wikipedia text). Rules:

- Latin script only, in the spelling in use today (oʻ gʻ sh ch). The revised
  alphabet of 2027 (ö ğ ş ç) is not generated.
- The corpus writes the two apostrophe letters with seven different
  characters. They are normalised to the official ones: U+02BB (ʻ) after o and
  g, U+02BC (ʼ, tutuq belgisi) anywhere else inside a word.
- Sentences are counted once after their digits are masked: the corpus holds
  thousands of generated village stubs that differ only by a number.
- A word must be accepted by the uz-hunspell dictionary (build time only, never
  shipped). A capitalised form is kept when the corpus prefers it away from
  sentence starts.

  pip install spylls
  python3 build_uzbek_word_list.py \
      --sentences uzb_community_2017/uzb_community_2017-sentences.txt \
      --hunspell hunspell/uz_UZ
"""
import argparse
import re
from pathlib import Path

from spylls.hunspell import Dictionary

SIZE = 12000
ROOT = Path(__file__).resolve().parents[2]
OUTPUTS = [
    ROOT / "android/app/src/main/assets",
    ROOT / "ios/TransKeyKeyboard/Resources",
]

OKINA = "ʻ"   # ʻ in oʻ and gʻ
TUTUQ = "ʼ"   # ʼ glottal stop / separator
APOSTROPHES = "'‘’ʻʼ`´"
TOKEN = re.compile("[A-Za-z]+(?:[" + APOSTROPHES + "][A-Za-z]+)*[" + APOSTROPHES + "]?")
NON_LATIN_LETTER = re.compile(r"[^\W\d_A-Za-z]")
# A sentence start, also behind an opening quote, bracket or list dash.
SENTENCE_BREAK = re.compile("[.!?:;][\\s\"'«»(\\[‘’“”„ʻʼ`´*\\-]*$|^[\\s\"'«(\\[‘“„ʻ`*\\-]*$")
DIGITS = re.compile(r"\d+")


def normalise(token):
    """token with every apostrophe variant replaced by the official letter."""
    out = []
    for i, ch in enumerate(token):
        if ch in APOSTROPHES:
            out.append(OKINA if i > 0 and token[i - 1] in "oOgG" else TUTUQ)
        else:
            out.append(ch)
    return "".join(out)


def count(path):
    """(all tokens by form, tokens away from sentence starts by form)."""
    total, inner, seen = {}, {}, set()
    with open(path, encoding="utf-8") as f:
        for line in f:
            text = line.rstrip("\n").split("\t", 1)[-1]
            key = DIGITS.sub("#", text)
            if key in seen:
                continue
            seen.add(key)
            for i, m in enumerate(TOKEN.finditer(text)):
                # A token glued to a non-Latin letter is part of a foreign word.
                before = text[m.start() - 1:m.start()]
                after = text[m.end():m.end() + 1]
                if NON_LATIN_LETTER.match(before) or NON_LATIN_LETTER.match(after):
                    continue
                word = normalise(m.group())
                if word[-1] in (OKINA, TUTUQ) and word[-2:-1] not in ("o", "O", "g", "G"):
                    word = word[:-1]  # a closing quote, not a letter
                total[word] = total.get(word, 0) + 1
                if not SENTENCE_BREAK.search(text[:m.start()]):
                    inner[word] = inner.get(word, 0) + 1
    return total, inner


def build(total, inner, dictionary):
    # Rank by the frequency of the word whatever its case.
    by_lower = {}
    for form, n in total.items():
        by_lower[form.lower()] = by_lower.get(form.lower(), 0) + n
    out = []
    for lower, _ in sorted(by_lower.items(), key=lambda kv: (-kv[1], kv[0])):
        if len(lower) < 2 or lower[-1] in (OKINA, TUTUQ) and len(lower) < 3:
            continue
        cap = lower[:1].upper() + lower[1:]
        prefer_cap = inner.get(cap, 0) >= 3 and inner.get(cap, 0) > inner.get(lower, 0)
        word = None
        for form in ((cap, lower) if prefer_cap else (lower, cap)):
            if dictionary.lookup(form):
                word = form
                break
        if word is None:
            continue
        out.append(word)
        if len(out) >= SIZE:
            break
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--sentences", required=True, help="Leipzig uzb_*-sentences.txt")
    ap.add_argument("--hunspell", required=True, help="path of uz_UZ without the extension")
    args = ap.parse_args()
    total, inner = count(args.sentences)
    words = build(total, inner, Dictionary.from_files(args.hunspell))
    for d in OUTPUTS:
        (d / "words_uz.txt").write_text("\n".join(words) + "\n", encoding="utf-8")
    print(f"uz: {len(words)} words, top: {' '.join(words[:12])}")


if __name__ == "__main__":
    main()

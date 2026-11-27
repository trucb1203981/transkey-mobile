#!/usr/bin/env python3
"""Build words_uz.txt, the Uzbek (Latin) list for the keyboard word suggestions.

wordfreq has no Uzbek data, so the ranking is counted here from three corpora:

- written: the Leipzig Corpora Collection file uzb_community_2017 (Uzbek
  Wikipedia text);
- spoken: the Mozilla Common Voice sentence collection for Uzbek and the
  transcripts of the ISSAI/TUIT Uzbek Speech Corpus (USC). Both hold dialogue,
  proverbs and news, so they supply the everyday words an encyclopedia lacks
  ("rahmat", "kechirasiz", "onam").

A word's score is its share of the written text times (1 - SPOKEN_SHARE) plus
its share of the spoken text times SPOKEN_SHARE. Rules:

- Latin script only, in the spelling in use today (oʻ gʻ sh ch). The revised
  alphabet of 2027 (ö ğ ş ç) is not generated.
- The corpus writes the two apostrophe letters with seven different
  characters. They are normalised to the official ones: U+02BB (ʻ) after o and
  g, U+02BC (ʼ, tutuq belgisi) anywhere else inside a word.
- Sentences are counted once after their digits are masked: the corpus holds
  thousands of generated village stubs that differ only by a number.
- A word must be accepted by the uz-hunspell dictionary (build time only, never
  shipped). A capitalised form is kept when the cased corpora prefer it away
  from sentence starts. The USC transcripts are all lowercase, so they never
  vote on case.
- A word's spoken share is the smaller of its shares in the two spoken
  corpora. Each one quotes a few novels at length, and this keeps their
  character names from outranking everyday words.

  pip install spylls duckdb
  python3 fetch_usc_text.py usc_text.txt
  python3 build_uzbek_word_list.py \
      --sentences uzb_community_2017/uzb_community_2017-sentences.txt \
      --common-voice sentence-collector.txt \
      --usc usc_text.txt \
      --hunspell hunspell/uz_UZ
"""
import argparse
import re
from pathlib import Path

from spylls.hunspell import Dictionary

SIZE = 12000
# Part of a word's score that comes from the spoken corpora.
SPOKEN_SHARE = 0.5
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
# A sentence start, also behind an opening quote, bracket, bullet or dash
# (dialogue lines open with a long dash).
OPENERS = "\\s\"'«»(\\[‘’“”„ʻʼ`´*\\-\N{EM DASH}\N{EN DASH}\N{BULLET}\N{HORIZONTAL ELLIPSIS}"
SENTENCE_BREAK = re.compile("[.!?:;\N{HORIZONTAL ELLIPSIS}][" + OPENERS + "]*$|^[" + OPENERS + "]*$")
# Each corpus holds several hundred thousand words; far fewer means a broken
# download, and an empty spoken corpus would zero every spoken share.
MIN_TOKENS = 200000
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


def by_lower(total):
    """Counts of each word whatever its case."""
    out = {}
    for form, n in total.items():
        out[form.lower()] = out.get(form.lower(), 0) + n
    return out


def share(counts):
    """Each word's share of its corpus, per million tokens."""
    size = sum(counts.values()) or 1
    return {w: n * 1e6 / size for w, n in counts.items()}


def build(written, spoken, inner, dictionary, spoken_share=SPOKEN_SHARE):
    """The list from the written counts, the counts of each spoken corpus and
    the cased counts away from sentence starts."""
    w_share = share(by_lower(written))
    shares = [share(by_lower(s)) for s in spoken]
    # A word is as common in speech as the spoken corpus that uses it least
    # says. Each one quotes a few novels at length, and the minimum keeps their
    # character names from outranking everyday words.
    s_share = {w: min(s.get(w, 0) for s in shares) for w in shares[0]}
    score = {}
    for w in set(w_share) | set(s_share):
        score[w] = (1 - spoken_share) * w_share.get(w, 0) + spoken_share * s_share.get(w, 0)
    out = []
    for lower, _ in sorted(score.items(), key=lambda kv: (-kv[1], kv[0])):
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
    ap.add_argument("--common-voice", required=True,
                    help="Common Voice server/data/uz/sentence-collector.txt")
    ap.add_argument("--usc", required=True, help="USC transcripts from fetch_usc_text.py")
    ap.add_argument("--hunspell", required=True, help="path of uz_UZ without the extension")
    ap.add_argument("--spoken-share", type=float, default=SPOKEN_SHARE)
    ap.add_argument("--out", help="write one file here instead of the app folders")
    args = ap.parse_args()
    if not 0 <= args.spoken_share <= 1:
        ap.error("--spoken-share must be between 0 and 1")
    written, inner = count(args.sentences)
    voice, cased = count(args.common_voice)
    usc, _ = count(args.usc)  # all lowercase: no vote on case
    for name, corpus in (("sentences", written), ("common-voice", voice), ("usc", usc)):
        size = sum(corpus.values())
        print(f"{name}: {size} tokens")
        if size < MIN_TOKENS:
            ap.error(f"--{name} holds {size} tokens, expected at least {MIN_TOKENS}: broken download?")
    for form, n in cased.items():
        inner[form] = inner.get(form, 0) + n
    words = build(written, [voice, usc], inner, Dictionary.from_files(args.hunspell), args.spoken_share)
    if args.out:
        Path(args.out).write_text("\n".join(words) + "\n", encoding="utf-8")
        print(f"uz: {len(words)} words -> {args.out}")
        return
    for d in OUTPUTS:
        (d / "words_uz.txt").write_text("\n".join(words) + "\n", encoding="utf-8")
    print(f"uz: {len(words)} words, top: {' '.join(words[:12])}")


if __name__ == "__main__":
    main()

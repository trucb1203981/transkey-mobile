#!/usr/bin/env python3
"""Fetch the transcripts of the ISSAI/TUIT Uzbek Speech Corpus (USC), text only.

ISSAI publishes the corpus as one 9.5 GB archive of audio. The same data is
mirrored on Hugging Face as parquet (murodbek/uzbek-speech-corpus, tagged
CC BY 4.0 like the original), which lets this script read the transcript
column alone over HTTP, about 5 MB. The revision is pinned so a rebuild reads
the same text.

  pip install duckdb
  python3 fetch_usc_text.py usc_text.txt
"""
import os
import sys

import duckdb

REVISION = "257f7e46f0a92d81ba00f22659ec93213a3b5f7e"
BASE = ("https://huggingface.co/datasets/murodbek/uzbek-speech-corpus/resolve/"
        + REVISION + "/data/")
FILES = (["train-%05d-of-00025.parquet" % i for i in range(25)]
         + ["test-%05d-of-00002.parquet" % i for i in range(2)]
         + ["validation-%05d-of-00002.parquet" % i for i in range(2)])
# The corpus holds about 108,000 utterances; far fewer means a broken download.
MIN_ROWS = 100000


def main():
    if len(sys.argv) != 2:
        sys.exit("usage: fetch_usc_text.py <out.txt>")
    out = sys.argv[1]
    con = duckdb.connect()
    con.execute("INSTALL httpfs; LOAD httpfs;")
    total = 0
    tmp = out + ".part"
    with open(tmp, "w", encoding="utf-8") as f:
        for name in FILES:
            # Any failed file aborts: a partial corpus would skew the ranking.
            rows = con.execute("SELECT sentence FROM read_parquet(?)", [BASE + name]).fetchall()
            for (sentence,) in rows:
                if sentence:
                    f.write(sentence.replace("\n", " ") + "\n")
            total += len(rows)
    if total < MIN_ROWS:
        os.remove(tmp)
        sys.exit(f"only {total} transcripts, expected at least {MIN_ROWS}")
    os.replace(tmp, out)
    print(f"usc: {total} transcripts -> {out}")


if __name__ == "__main__":
    main()

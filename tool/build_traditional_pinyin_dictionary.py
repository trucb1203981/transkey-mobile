#!/usr/bin/env python3
"""Build Traditional Pinyin data from CC-CEDICT with existing jieba ranks.

Dictionary data: CC BY-SA 4.0, https://www.mdbg.net/chinese/dictionary?page=cc-cedict
Frequency ranks: jieba (MIT), https://github.com/fxsjy/jieba
"""
import argparse
import gzip
import hashlib
import json
from pathlib import Path
import re
import sqlite3


def build(source: Path, simplified: Path, output: Path):
    if output.exists():
        raise ValueError(f'Refusing to overwrite an existing dictionary: {output}')
    with sqlite3.connect(f'{simplified.resolve().as_uri()}?mode=ro', uri=True) as base:
        ranks = {(pinyin, word): freq for pinyin, word, freq in base.execute('SELECT pinyin, hanzi, freq FROM zhdict')}
        # Keep the validated Pinyin syllables; CC-CEDICT also contains Latin
        # initialisms whose individual letters are not Pinyin syllables.
        syllables = {row[0] for row in base.execute('SELECT s FROM syllables')}
    entries = {}
    source_bytes = source.read_bytes()
    content = gzip.decompress(source_bytes).decode('utf-8') if source.suffix == '.gz' else source_bytes.decode('utf-8')
    for line in content.splitlines():
        match = re.match(r'^(\S+) (\S+) \[([^\]]+)\] /', line)
        if not match:
            continue
        traditional, word, reading = match.groups()
        parts = [re.sub(r'[1-5]', '', part.lower().replace('u:', 'v').replace('ü', 'v')) for part in reading.split()]
        if not parts or not all(re.fullmatch('[a-z]+', part) for part in parts):
            continue
        key = ''.join(parts)
        rank = ranks.get((key, word), 0)
        entries[key, traditional] = max(rank, entries.get((key, traditional), 0))
    if len(entries) < 100_000:
        raise ValueError(f'Unexpectedly small CC-CEDICT source: {len(entries)} entries')
    metadata = {
        'script': 'Traditional Chinese',
        'dictionary_source': 'https://www.mdbg.net/chinese/dictionary?page=cc-cedict',
        'dictionary_license': 'CC BY-SA 4.0',
        'frequency_source': 'jieba, copyright Sun Junyi, MIT License',
        'source_sha256': hashlib.sha256(source_bytes).hexdigest(),
        'simplified_dictionary_sha256': hashlib.sha256(simplified.read_bytes()).hexdigest(),
    }
    with sqlite3.connect(output) as db:
        db.executescript('''
            CREATE TABLE zhdict(pinyin TEXT NOT NULL, hanzi TEXT NOT NULL, freq INT NOT NULL);
            CREATE TABLE syllables(s TEXT PRIMARY KEY);
            CREATE TABLE metadata(key TEXT PRIMARY KEY, value TEXT NOT NULL);
        ''')
        db.executemany('INSERT INTO zhdict VALUES (?, ?, ?)', [(key, word, rank) for (key, word), rank in sorted(entries.items())])
        db.executemany('INSERT INTO syllables VALUES (?)', [(s,) for s in sorted(syllables)])
        db.executemany('INSERT INTO metadata VALUES (?, ?)', sorted(metadata.items()))
        db.execute('CREATE INDEX pinyin_freq ON zhdict(pinyin, freq DESC)')
        db.commit()
        assert db.execute('PRAGMA integrity_check').fetchone()[0] == 'ok'
    return {'entries': len(entries), 'syllables': len(syllables), 'bytes': output.stat().st_size, 'sha256': hashlib.sha256(output.read_bytes()).hexdigest(), **metadata}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path)
    parser.add_argument('simplified', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    print(json.dumps(build(args.source, args.simplified, args.output), indent=2))

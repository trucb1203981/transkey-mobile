# Traditional Chinese Pinyin dictionary

The offline Traditional Pinyin mode uses a separate CC-CEDICT dictionary. Its candidates retain the source Traditional headwords, including word-specific distinctions such as hair versus development. The original Simplified database remains unchanged. Both iOS and Android bundle identical Traditional data.

## Sources and licensing

Dictionary entries come from [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict), licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). This derived dictionary remains under CC BY-SA 4.0. Existing Simplified dictionary ranks are reused when the Pinyin and Simplified headword match; those frequencies originate from [jieba](https://github.com/fxsjy/jieba), MIT License, copyright Sun Junyi. The app license page already credits both sources.

The generator keeps the existing validated Pinyin syllable inventory. Latin initials in CC-CEDICT headwords do not become new syllables, so invalid Pinyin is not segmented into Latin dictionary entries.

## Reproduce

Download the UTF-8 gzip archive linked from CC-CEDICT. Run `python3 tool/build_traditional_pinyin_dictionary.py <cedict.txt.gz> ios/TransKeyKeyboard/Resources/zhdict.db <new-output.db>` from the mobile repository. The generator refuses to overwrite an existing output. Copy the validated output to `ios/TransKeyKeyboard/Resources/zhdict_traditional.db` and `android/app/src/main/assets/zhdict_traditional.db`. iOS includes resources through its synchronized keyboard folder. Android keeps a separate local copy/version filename and does not use the old Simplified-only downloadable pack for Traditional mode.

Source archive SHA256: `b8c062da61ed1709c52a2a26370f18dfc0fcd4d4c487a9628fa73eb336e341e4`.
Simplified rank source SHA256: `cd62725ae20dee008664a082f7f07bb26515d1eda7028b4570a1a748d07b2723`.
Traditional output SHA256: `88aee3e21d45b05b95912dc37518bc94b39e91d27a7798f319b7aca2e004e64f`.
Rows: 122615; validated syllables: 419; uncompressed bytes: 5607424.

Each database also records source and license metadata. Reproduction requires the same archive and Simplified rank source hashes, since the upstream download changes over time.

## Native regression check

Compile `ios/TransKeyKeyboard/CJKDictionary.swift`, `ios/TransKeyKeyboard/PinyinHanziConverter.swift` and `test/native/pinyin_script_test.swift` with `swiftc`. Place both `zhdict.db` and `zhdict_traditional.db` beside the executable so `Bundle.main` resolves the real bundled data. Run the executable. It checks top candidates, word-specific Traditional forms, deduplication, predictions, segmentation, deletion/switching queries and invalid input, across both scripts.

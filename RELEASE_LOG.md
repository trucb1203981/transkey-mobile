# TransKey Mobile - Release Log

What each version actually shipped, and where it went. This file is the HISTORY;
`RELEASE.md` is the RUNBOOK (how to ship).

**Read this before writing release notes for a new version.** It answers the two
questions that otherwise get guessed, and guessing them is what makes a new
version's notes repeat or contradict the previous one:

1. What did the previous version already tell users? New notes must not repeat it.
2. Did the previous version actually reach the store? If it never shipped, its
   content is still unannounced and the new notes must cover BOTH versions.

**Store status vocabulary - record what is known, never infer:**
`not submitted` | `uploaded` | `in review` | `live` | `rejected` | `unknown`

Android and iOS release independently, so each gets its own status line. Write
`unknown` rather than a guess, and update the entry when the status changes.
Building an artifact is NOT the same as uploading it, and uploading is NOT the
same as being live.

---

## 2.10.0+36 - 2026-11-28

- **Play:** in review. 2026-11-28: AAB uploaded to a new Production release (full rollout, 9/9 locales of notes) and saved; Publishing overview listed `36 (2.10.0)` under "Changes not yet submitted for review" with quick checks running. Sent for review 2026-11-28 about 01:10: Play Console showed "1 change sent for review" and moved `36 (2.10.0)` to "Changes in review" (quick checks still running; the page said changes go to review once they pass). Managed publishing is ON, so after approval it waits until the owner presses Publish. AAB `2.10.0(36)` built 2026-11-28 00:31 from fdc83ef (96.8MB, sha256 e38a2efb01a6d5a6..., upload key CN=truc.nguyen, versionName 2.10.0 read from the bundle manifest, Uzbek word list present). Copy at ~/Desktop/TransKey-2.10.0/TransKey-2.10.0-36.aab.
- **App Store:** uploaded. Delivered through Transporter 2026-11-28 00:54; Transporter showed "The app has finished processing". No 2.10.0 version was created in App Store Connect yet, no What's New entered, not submitted for review. IPA `2.10.0(36)` exported 2026-11-28 00:34 from fdc83ef (72.8MB, sha256 4c641d8fd87ef8f5..., signed `Apple Distribution: Nguyen Trung Truc (W3F8J2QC69)`, arm64-only, Runner and both extensions 2.10.0(36), Uzbek word list in the keyboard extension). Copy at ~/Desktop/TransKey-2.10.0/TransKey-2.10.0-36.ipa.
- **Commits:** `b9a4b5b..` the `chore: bump version to 2.10.0+36` commit (ce0275a Uzbek typing mode; 4f03204 Uzbek in the built-in language lists; a7ee752, 9aae6f3 Uzbek word suggestions; 636f65b, 70c9c26, 334e961 long-press popup fixes; fad42e5, d6e5ba6, 2248052 read aloud online voices and device-voice fallback; db807db, 7bfdf6d Android voice typing false network error and red mic; 4afa33d, 94c5024, 4fd074a keyboard returns to letters after the number or symbol page; c51dee4 sentence capital after an opening quote; 6564fe5, 498c5af, 4ce799f iOS sentence capital and caps lock across a typing-language switch, no capital when the host reports no text; 06fd12a iOS share extension localized, daily-limit messages name the feature; a3ff843 upgrade sheet names the used-up feature; 7689390 Vietnamese wording for refine; e364fe1 docs only)
- **Built from a clean git worktree of the bump commit**, so the uncommitted work in the main tree (TKVI trace logs in TransKeyIME.kt, iOS keyboard undo follow-ups) is NOT in either artifact. The iOS device tests of 2026-11-28 ran on a working-tree build that did include that work.

Shipped in this version:
- Uzbek (revised Latin) typing mode with long-press letters and word suggestions from a blended written and spoken word list (Android + iOS); Uzbek offered in the built-in language lists
- Read aloud: online voices restored, falls back to the device voice when the voice service is silent or stalls
- Android: voice typing no longer reports a network error on a second dictation; the mic does not stay red when dictation cannot start
- Keyboard: returns to letters after a space, an apostrophe or a picked suggestion typed from the number or symbol page (Android + iOS); the sentence capital survives an opening quote or bracket
- iOS keyboard: sentence capital and caps lock survive a typing-language switch; no capital when the host app reports no text before the caret
- iOS share extension in the user's language; daily-limit messages and the upgrade sheet name the feature that ran out

⚠ **App Store notes fold in 2.9.0**, which never reached iOS (the App Store was on 2.8.0 when this was written, confirmed 2026-11-28 through Apple's public lookup): the Traditional Chinese item comes from 2.9.0. Play was on 2.9.0 (the public listing showed the 2.9.0 notes, updated 2026-11-16), so the Play notes cover only what is new since it.
- **Not checked on a device before the build:** caps lock across a language switch and the double-space period on iOS (the test tool cannot tap twice within 0.3 s); the "no text before the caret" rule outside Notes.
- **The next release must NOT repeat:** Uzbek typing, read aloud reliability, the voice typing error, or the keyboard returning to letters, on either store, nor Traditional Chinese on the App Store, once this version is live.

en-US notes - Play (the other 8 locales mirror these bullets):
```
• Type in Uzbek, with word suggestions as you type
• Read aloud is more reliable, with a backup voice when the connection is slow
• Voice typing no longer shows a connection error by mistake
• The keyboard returns to letters by itself after a number or symbol
• Smoother performance and bug fixes
```

en-US notes - App Store (the other 13 locales mirror these bullets):
```
• Type in Uzbek, with word suggestions as you type
• Traditional Chinese is now its own language: type it, scan it with the camera, or speak it
• Read aloud is more reliable, with a backup voice when the connection is slow
• The keyboard returns to letters by itself after a number or symbol
• Smoother performance and bug fixes
```

---

## 2.9.0+35 - 2026-11-15

- **Play:** live. The public Play listing showed the 2.9.0 notes on 2026-11-28 ("Updated on Nov 16, 2026"). Earlier record: in review. AAB `2.9.0(35)` (96.7MB, sha256 f8dc4a09d98fc14f..., upload key CN=truc.nguyen) uploaded to a Production release (full rollout, 9/9 locales of notes); Play Console showed `35 (2.9.0)`. Sent for review 2026-11-16 via Publishing overview (pre-review quick checks were still running when recorded; the page said changes go to review once they pass). Managed publishing is ON, so after approval it waits in "Changes ready to publish" until the owner presses Publish. Copy at ~/Desktop/TransKey-2.9.0/TransKey-2.9.0-35.aab. Same day: internal testing track moved from 22 (2.0.2) to 34 (2.8.0) to clear the Billing Library 8 policy warning, which listed only bundle 22.
- **App Store:** not submitted. No IPA was built for this version; this release is Android only.
- **Commits:** `8751053..` the `chore: bump version to 2.9.0+35` commit (443f777 cache expiry; 7a8fcbe one request builder; 6a8726f iOS token handoff; 4e85476 language swap; 2746e3b reply suggestion into input; aad1650 localized bubble and keyboard errors; 1851901 keyboard drafts to the reply language; 2240810 close result panel after copy; 3a4c255, b99f6e9 iOS keyboard and share fixes; f5e26b4, b44c3ed, c33a630 Traditional Chinese pinyin keyboard; f54714c, 535f046 Traditional Chinese as a separate language, OCR and voice; 011a07c quick entry points; 2aadf1c device-language defaults; 4d9b701, 736374b setup offers the widget and tile; 5a4f45d, bc5a418, 2bf8933 docs only)
- **Built from a clean git worktree of the bump commit**, so the uncommitted work in the main tree (TKVI trace logs in TransKeyIME.kt, iOS keyboard undo follow-ups) is NOT in the artifact.

Shipped in this version:
- Android: translate copied text from a Quick Settings tile, a home-screen widget and app-icon shortcuts; the setup screen offers to add the widget and the tile
- First run: the target language and the bubble UI default to the device language (existing installs keep their choice)
- Traditional Chinese as its own language: language list, pinyin keyboard mode, camera OCR, voice input (both platforms in code; iOS not shipped in this version)
- Fixes: tapped reply suggestion goes into the input, keyboard drafts go to the reply language, bubble and keyboard errors in the user's language, language swap with an auto source, shared translation cache expiry

⚠ **iOS has not received any of this.** The App Store is still on 2.8.0, so the next App Store notes must cover Traditional Chinese, the reply and language fixes and the iOS keyboard and share fixes. The quick entry points are Android only.
- **The next Play release must NOT repeat:** one-tap translate from Quick Settings / widget / app icon, starting in the phone's language, Traditional Chinese, or the reply suggestion reliability item, once this version is live.

en-US notes - Play (the other 8 locales mirror these bullets):
```
• Translate copied text in one tap from Quick Settings, a home screen widget, or by holding the app icon
• TransKey now starts in your phone's language and translates into it by default
• Traditional Chinese is now its own language: type it, scan it with the camera, or speak it
• Reply suggestions on the keyboard are more reliable, and messages appear in your language
• Smoother performance and bug fixes
```

---

## 2.8.0+34 - 2026-11-01

- **Play:** live. Confirmed 2026-11-15 in Play Console (Production shows "Available on Google Play", full rollout, last updated 2026-11-01). Production release `34 (2.8.0)` (full rollout, 9/9 locales of notes) sent for review 2026-11-01 ~00:27 via Play Console; Managed publishing is ON, so after approval it waits in "Changes ready to publish" until the owner presses Publish. AAB `2.8.0(34)` built 2026-11-01 00:12 (93.5MB, sha256 d3ec68ab10bf4ebb...), signed with the upload key (CN=truc.nguyen), versionName 2.8.0 verified inside the bundle manifest. Copy at ~/Desktop/TransKey-2.8.0/TransKey-2.8.0-34.aab.
- **App Store:** live. Apple's public lookup returned version 2.8.0 on 2026-11-28 (release date 2026-11-01). Earlier record: in review. Submitted 2026-11-01 00:37 (App Store Connect shows "2.8.0 Waiting for Review", build 34 attached, What's New in all 13 localized locales). First "Add for Review" was refused until the new age rating questions were answered: only the two blank ones were filled (Social Media = No, Social Media Disabled for Users Under 13 = No; TransKey has no feed or social features), every earlier answer kept as the owner left it (Advertising = Yes, the rest No/None); calculated rating stays 4+. IPA `2.8.0(34)` exported 2026-11-01 00:17 (69.6MB, sha256 230b4c81042d5058...), signed `Apple Distribution: Nguyen Trung Truc (W3F8J2QC69)`, arm64-only, Runner and both extensions 2.8.0(34).
- **Commits:** `fbb2aca..` the `chore: bump version to 2.8.0+34` commit (dac7510, 2d806da iOS keyboard field-walk fixes; 775db95 Telex vowel swap fix; 586dbae Android VI strip like QuickType; 8b4b005 EN suggestions; b78ffe9 DE/FR/ES/IT/PT suggestions; 78fa40a misspelling filter + German ß; 9175678 iOS emoji key; 7944f4c, de8d70f floating glass tab bar; 87baa2b glass top bars; 989a3e0 transkey://setup deep link; 64bafe3 store-update banner)
- **Built from a clean git worktree of the bump commit**, so the uncommitted work in the main tree (another session's language catalog, Chinese traditional dictionary, Pinyin and TransKeyIME changes with TKVI trace logs) is NOT in either artifact.

Shipped in this version:
- Word suggestions while typing in English, German, French, Spanish, Italian, Portuguese (Android + iOS)
- Android: Vietnamese suggestion strip laid out like iOS QuickType
- iOS: emoji key on the QWERTY keyboard
- Floating Liquid Glass tab bar and top bars (both platforms)
- Home banner when the store has a newer version; tap opens the store
- Fixes: Telex circumflex/breve swap, iOS keyboard on X (twitter) fields

⚠ **Play notes fold in 2.7.0 and 2.7.1**, which never reached Play (Play is still on 2.6.0): the "read aloud keeps working when the connection drops" item comes from 2.7.0. App Store notes cover only what is new since 2.7.1.
- **The next release must NOT repeat:** word suggestions, the emoji key, the floating design, the update notice, or read aloud retry, on either store, once this version is live.

en-US notes - App Store (the other 13 locales mirror these bullets):
```
• Word suggestions as you type in English, German, French, Spanish, Italian and Portuguese
• New emoji key right on the keyboard
• A fresh floating design for the menu bar and screen headers
• See in the app when a new version is ready, and update in one tap
• Smoother performance and bug fixes
```

en-US notes - Play (the other 8 locales mirror these bullets):
```
• Word suggestions as you type in English, German, French, Spanish, Italian and Portuguese
• Clearer Vietnamese word suggestions, laid out like the iPhone keyboard
• A fresh floating design for the menu bar and screen headers
• See in the app when a new version is ready, and update in one tap
• Read aloud keeps working when your connection briefly drops, plus bug fixes
```

---

## 2.7.1+33 - 2026-10-25

- **Play:** not submitted. AAB `2.7.1(33)` built 2026-10-25 01:21 (93.2MB, sha256 49dc6b4533ff25e4...), `versionName 2.7.1` / `versionCode 33` verified inside the bundle manifest.
- **App Store:** not submitted. IPA `2.7.1(33)` built 2026-10-25 01:24 (69.3MB, sha256 81395b4fa0e84bfc...), verified arm64-only and `2.7.1(33)` in Runner plus both extensions, no traditional-Chinese dictionary bundled. 2.7.0 was still "Waiting for Review" when this was built.
- **Commits:** `e28ea70..` the `chore: bump version to 2.7.1+33` commit (e38675a whole-field keyboard actions; e4a4206, d4f1211 docs only)
- **Built WITHOUT** the uncommitted work in the tree (traditional-Chinese dictionary, plus two untested follow-ups to e38675a: undo bound to the field's `documentIdentifier` and a 10 s expiry): stashed during the build, restored after.

Shipped in this version:
- iOS: Reply, Translate and Refine on the keyboard send and replace the WHOLE field, not just the caret's line or sentence (prod logs showed 54 of 794 characters sent); Undo restores the whole original
- Android: no change (it already read the whole field)

⚠ **Notes coverage folds in 2.7.0 on BOTH stores.**
- **Play:** 2.7.0 was never submitted to Play, so the Play notes are the 2.7.0 Play set unchanged (read aloud retry). The keyboard fix is iOS-only and is not mentioned.
- **App Store:** 2.7.0 was only "Waiting for Review", so the notes repeat its number pad and read aloud items next to the new keyboard fix. If 2.7.0 goes live first, that overlap is harmless.
- **The next release must NOT repeat:** whole-message Reply/Refine, the number pad, or read aloud retry, on either store, once this version is live.

en-US notes - App Store (the other 13 locales mirror these bullets):
```
• Reply and Refine on the keyboard now work on your whole message, not just one line
• Number fields now open a number pad automatically
• The number pad looks and works just like the iPhone's
• Read aloud keeps working when your connection briefly drops
• Smoother performance and bug fixes
```

en-US notes - Play (the other 8 locales mirror these bullets):
```
• Read aloud keeps working when your connection briefly drops
• Translate copied text right on your keyboard
• Clearer, easier-to-read comic and manga translations
• Point your camera at a menu to see dishes in your language
• Smoother performance and bug fixes
```

---

## 2.7.0+32 - 2026-10-24

- **Play:** not submitted. AAB `2.7.0(32)` built 2026-10-24 17:01 from e28ea70 (93.2MB, sha256 6f8f0ae28c098a94...), `versionName 2.7.0` verified inside the bundle manifest.
- **App Store:** in review. Submitted 2026-10-24 17:23 (App Store Connect shows "Waiting for Review", build 32 attached, What's New filled in all 13 localized locales; Arabic is not localized on the listing). IPA `2.7.0(32)` built 2026-10-24 16:55 from e28ea70 (71.3MB, sha256 a21f77504e6c672d...), verified arm64-only, `2.7.0(32)` in Runner plus both extensions, number pad present in the keyboard binary, no traditional-Chinese dictionary bundled.
- **Commits:** `5b60e8d..e28ea70` (12fa550 speech retry; 374a393, bd497ce, 9095f6a, 45c66a2 iOS number pad; b9641e7 docs only; e28ea70 bump)
- **Built WITHOUT** the uncommitted traditional-Chinese dictionary work left in the tree since 2026-09-13 (stashed during the build, restored after): it was never reviewed or tested.

Shipped in this version:
- iOS: digit-only fields (number pad, decimal pad) open a number pad matching the iOS 27 system pad, with no suggestion bar; numbers-and-punctuation fields open the numbers layer
- iOS: a field switch re-matches the keyboard layer to the field type
- Both: read aloud retries a dropped connection before audio starts instead of failing

Notes coverage: 2.6.0 was confirmed LIVE on both stores (measured 2026-10-24), so these notes cover only what is new since 2.6.0. The number pad is iOS-only, so the Play notes do not mention it.

en-US notes as published - App Store (the other 13 locales mirror these bullets):
```
• Number fields now open a number pad automatically
• The number pad looks and works just like the iPhone's
• Read aloud keeps working when your connection briefly drops
• Point your camera at a menu to see dishes in your language
• Smoother performance and bug fixes
```

en-US notes as published - Play (the other 8 locales mirror these bullets):
```
• Read aloud keeps working when your connection briefly drops
• Translate copied text right on your keyboard
• Clearer, easier-to-read comic and manga translations
• Point your camera at a menu to see dishes in your language
• Smoother performance and bug fixes
```

---

## 2.6.0+31 - 2026-09-12

- **Play:** live. Confirmed 2026-10-24: the public Play listing shows version 2.6.0. AAB `2.6.0(31)` built 2026-09-12 21:28 (93.1MB), verified `versionName 2.6.0` inside the bundle manifest.
- **App Store:** live. Confirmed 2026-10-24: the iTunes lookup API reports 2.6.0, released 2026-09-13. IPA `2.6.0(31)` built 2026-09-12 21:39 (71.7MB), verified arm64-only and `2.6.0(31)` in Runner plus both extensions.
- **Commits:** `d53dcd8..5b60e8d` (5b60e8d: natural-voice read aloud + bump, one commit)

Shipped in this version:
- Read aloud now uses natural online voices, with the device voice kept as the offline mode
- Voice and reading-speed picker per language, remembered per language
- The Android floating button reads aloud through the same voice engine as the app
- Clear localized messages when a language has no voice or playback fails

⚠ **Notes coverage differs per store this time.**
- **Play notes cover 2.6.0 ONLY.** They assume 2.5.1 reached users. 2.5.1's Play status is still
  `unknown` - if it never went live, the 2.5.0/2.5.1 items (guided setup, VNI, paste to translate)
  are still unannounced on Play and must be folded into the NEXT Play release.
- **App Store notes deliberately cover 2.5.0 + 2.5.1 + 2.6.0**, because neither 2.5.0 nor 2.5.1 was
  ever submitted to Apple. **Do NOT repeat guided setup, VNI or paste to translate in the next
  App Store release.**

en-US notes as published - Play (the other 8 locales mirror these bullets):
```
• Translations can now be read aloud in a natural-sounding voice
• Choose a natural online voice or an offline device voice, and set the speed
• The floating TransKey button reads text aloud in the same natural voice
• Point your camera at a menu to see dishes in your language
• Smoother performance and bug fixes
```

en-US notes as published - App Store (the other 13 locales mirror these bullets):
```
• Translations can now be read aloud in a natural-sounding voice
• A guided setup shows you exactly how to turn TransKey on
• A new way to type Vietnamese, with smarter word correction
• Paste text and translate it in one tap
• Faster keyboard, more accurate typing, and bug fixes
```

---

## 2.5.1+30 - 2026-09-08

- **Play:** unknown. AAB `2.5.1(30)` built 2026-09-08 10:27 (84MB), upload not confirmed in-session.
- **App Store:** not submitted. IPA build attempted twice on 2026-09-08, both runs killed before producing an artifact.
- **Commits:** `9595273..d53dcd8` (f5be46e, 1cd71c8, bump d53dcd8)

Shipped in this version:
- Keyboard performance improvements and camera text recovery
- Source language metadata accepted from all API features

⚠ **Notes coverage: the published notes for 2.5.1 deliberately cover BOTH 2.5.0 and 2.5.1**,
because 2.5.0's store status was never recorded and its features may never have been
announced to users. **Do NOT repeat the 2.5.0 items (guided setup, VNI, paste to translate)
in 2.5.2's notes.**

en-US notes as published (the other 8 Play / 13 App Store locales mirror these bullets):
```
• A guided setup now shows you exactly how to turn TransKey on
• A new way to type Vietnamese, with smarter word correction
• Paste text and translate it in one tap
• Point your camera at a menu to see dishes in your language
• Faster keyboard, more accurate typing, and bug fixes
```

---

## 2.5.0+29 - 2026-09-07

- **Play:** unknown (not recorded at the time)
- **App Store:** unknown (not recorded at the time)
- **Commits:** `03b15f8..9595273` (7e7219e, b760672, e8ae1d3, 6e34144, 9da02f4, e3d63cb, bump 9595273)

Shipped in this version:
- Guided setup hub walking a new user through enabling the TransKey button and the keyboard
- VNI Vietnamese input mode, shown as "Tiếng Việt (VNI)" in the language picker
- Vietnamese word correction and touch-bias key targeting
- Paste action in the keyboard, and paste-and-translate in the app
- Google Play Billing Library 8.3.0 via purchases_flutter 10.x
- Separate Dịch/Trả lời language pair on Android, matching iOS
- Device name sent to the server for admin device management

Release notes: none recorded. This is the gap that created the 2.5.1 overlap above.

---

## Before 2.5.0

Not logged. This file was created on 2026-09-08, so earlier versions have no
recorded store status or notes. Reconstruct from
`git log --grep="bump version"` and from the auto-memory entries
`project_ios_rejection_2026_06_18` (2.0.3+23 was rejected on 5 guidelines) and
`project_ios_audit_fixes_2026_07_10` (2.4.0+27 built, not pushed) if you need it.

Known bump history: 2.4.0+27 (2026-07-10), 2.3.0+26 (2026-07-09), 2.0.2+22 (2026-06-03).

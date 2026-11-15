import UIKit

/// TransKey custom keyboard, styled after the native iOS system keyboard
/// (iPhone users keep their muscle memory: same layout, key shapes, dynamic
/// light/dark colors, double-space period, auto-capitalization), with the
/// Vietnamese Telex engine and word suggestions ported from Android.
class KeyboardViewController: UIInputViewController {

    // MARK: - Key model

    fileprivate enum KeyType {
        case char(String)       // letter / digit / symbol
        case shift
        case backspace
        case toNumbers          // "123"
        case toSymbols          // "#+="
        case toLetters          // "ABC"
        case globe
        case emoji              // opens the emoji picker
        case space
        case ret
    }

    fileprivate enum Layer {
        case letters, numbers, symbols
        case numpad // iPhone number pad: 3x4 digit grid for digit-only fields
    }

    private enum ShiftState {
        case off, oneShot, locked
    }

    fileprivate final class KeyButton: UIButton {
        var keyType: KeyType = .char("")
    }

    /// Feature chip with the TransKey home gradient (#6366F1 → #A855F7),
    /// matching the Android suggestion-strip chips so the actions stand out.
    fileprivate final class GradientPillButton: UIButton {
        private let grad = CAGradientLayer()

        override init(frame: CGRect) {
            super.init(frame: frame)
            grad.colors = [
                UIColor(red: 0.388, green: 0.400, blue: 0.945, alpha: 1).cgColor,
                UIColor(red: 0.659, green: 0.333, blue: 0.969, alpha: 1).cgColor,
            ]
            grad.startPoint = CGPoint(x: 0, y: 0.5)
            grad.endPoint = CGPoint(x: 1, y: 0.5)
            layer.insertSublayer(grad, at: 0)
            layer.masksToBounds = true
        }

        required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

        override func layoutSubviews() {
            super.layoutSubviews()
            grad.frame = bounds
            layer.cornerRadius = bounds.height / 2
        }
    }

    // MARK: - Layouts (Apple iPhone portrait layouts per input language)

    /// One letters layout per input language. `shiftRows` is an explicit
    /// shifted character layer (Thai second layer, Korean double jamo); nil
    /// means shift uppercases the same rows (Latin, Cyrillic). `hasShift`
    /// false hides the shift key entirely (Arabic has no case), matching the
    /// system keyboards.
    fileprivate struct LangLayout {
        let rows: [[String]]
        let shiftRows: [[String]]?
        let hasShift: Bool
    }

    private static let latinLayout = LangLayout(
        rows: [
            ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
            ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
            ["z", "x", "c", "v", "b", "n", "m"],
        ],
        shiftRows: nil,
        hasShift: true
    )

    /// Layouts mirror the system keyboards (ЙЦУКЕН, Arabic, Kedmanee,
    /// Dubeolsik) so users keep their habits; row splits match the Android
    /// TransKey layouts.
    private static let langLayouts: [String: LangLayout] = [
        // VNI is QWERTY plus a permanent digits row: in this mode the digits ARE
        // the tone/shape modifiers, so they must be one tap away. Android does
        // the same in res/xml/keyboard_vietnamese_vni.xml.
        "vi_vni": LangLayout(
            rows: [
                ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
                ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
                ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
                ["z", "x", "c", "v", "b", "n", "m"],
            ],
            shiftRows: nil,
            hasShift: true
        ),
        "ru": LangLayout(
            rows: [
                ["й", "ц", "у", "к", "е", "н", "г", "ш", "щ", "з", "х"],
                ["ф", "ы", "в", "а", "п", "р", "о", "л", "д", "ж", "э"],
                ["я", "ч", "с", "м", "и", "т", "ь", "б", "ю"],
            ],
            shiftRows: nil,
            hasShift: true
        ),
        "ar": LangLayout(
            rows: [
                ["ض", "ص", "ث", "ق", "ف", "غ", "ع", "ه", "خ", "ح", "ج", "د"],
                ["ش", "س", "ي", "ب", "ل", "ا", "ت", "ن", "م", "ك", "ط"],
                ["ذ", "ئ", "ء", "ؤ", "ر", "ى", "ة", "و", "ز", "ظ"],
            ],
            shiftRows: nil,
            hasShift: false
        ),
        "th": LangLayout(
            rows: [
                ["ๅ", "/", "_", "ภ", "ถ", "ุ", "ึ", "ค", "ต", "จ", "ข", "ช"],
                ["ๆ", "ไ", "ำ", "พ", "ะ", "ั", "ี", "ร", "น", "ย", "บ", "ล"],
                ["ฟ", "ห", "ก", "ด", "เ", "้", "่", "า", "ส", "ว", "ง", "ฃ"],
                ["ผ", "ป", "แ", "อ", "ิ", "ื", "ท", "ม", "ใ", "ฝ"],
            ],
            shiftRows: [
                ["+", "๑", "๒", "๓", "๔", "ู", "฿", "๕", "๖", "๗", "๘", "๙"],
                ["๐", "\"", "ฎ", "ฑ", "ธ", "ํ", "๊", "ณ", "ฯ", "ญ", "ฐ", ","],
                ["ฤ", "ฆ", "ฏ", "โ", "ฌ", "็", "๋", "ษ", "ศ", "ซ", ".", "ฅ"],
                ["(", ")", "ฉ", "ฮ", "ฺ", "์", "?", "ฒ", "ฬ", "ฦ"],
            ],
            hasShift: true
        ),
        "ko": LangLayout(
            rows: [
                ["ㅂ", "ㅈ", "ㄷ", "ㄱ", "ㅅ", "ㅛ", "ㅕ", "ㅑ", "ㅐ", "ㅔ"],
                ["ㅁ", "ㄴ", "ㅇ", "ㄹ", "ㅎ", "ㅗ", "ㅓ", "ㅏ", "ㅣ"],
                ["ㅋ", "ㅌ", "ㅊ", "ㅍ", "ㅠ", "ㅜ", "ㅡ"],
            ],
            shiftRows: [
                ["ㅃ", "ㅉ", "ㄸ", "ㄲ", "ㅆ", "ㅛ", "ㅕ", "ㅑ", "ㅒ", "ㅖ"],
                ["ㅁ", "ㄴ", "ㅇ", "ㄹ", "ㅎ", "ㅗ", "ㅓ", "ㅏ", "ㅣ"],
                ["ㅋ", "ㅌ", "ㅊ", "ㅍ", "ㅠ", "ㅜ", "ㅡ"],
            ],
            hasShift: true
        ),
    ]

    private var currentLayout: LangLayout {
        Self.langLayouts[inputLang] ?? Self.latinLayout
    }

    /// The character rows currently on screen (letters follow the input
    /// language and the shift layer; numbers/symbols are language-neutral).
    private func activeCharRows() -> [[String]] {
        switch layer {
        case .numbers: return numberRows
        case .symbols: return symbolRows
        case .numpad: return Self.numpadRows
        case .letters:
            let lay = currentLayout
            if shiftState != .off, let sr = lay.shiftRows { return sr }
            return lay.rows
        }
    }

    private let numberRows = [
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
        ["-", "/", ":", ";", "(", ")", "$", "&", "@", "\""],
        [".", ",", "?", "!", "'"],
    ]
    private let symbolRows = [
        ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="],
        ["_", "\\", "|", "~", "<", ">", "€", "£", "¥", "•"],
        [".", ",", "?", "!", "'"],
    ]
    /// Digit rows of the number pad; the bottom row (decimal / 0 / delete) is
    /// built separately because its keys depend on the field type.
    private static let numpadRows = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]]
    /// Letter hints under the digits, exactly as on the system number pad.
    private static let numpadHints: [String: String] = [
        "2": "ABC", "3": "DEF", "4": "GHI", "5": "JKL",
        "6": "MNO", "7": "PQRS", "8": "TUV", "9": "WXYZ",
    ]

    /// English names keep typing modes identifiable across interface languages.
    static let typingLanguageNames: [String: String] = [
        "vi": "Vietnamese (Telex)", "vi_vni": "Vietnamese (VNI)",
        "en": "English", "ja": "Japanese (Romaji)", "ja_flick": "Japanese (Flick)",
        "zh": "Chinese (Simplified)", "zh-TW": "Chinese (Traditional)",
        "ko": "Korean (2-set)", "fr": "French", "es": "Spanish",
        "de": "German", "ru": "Russian (Standard)", "th": "Thai", "id": "Indonesian",
        "pt": "Portuguese", "it": "Italian", "ar": "Arabic",
    ]

    // MARK: - State

    private var layer: Layer = .letters
    /// Keyboard type of the field the layer was last matched to; a change
    /// means the user moved to another kind of field (see syncLayerToField).
    private var fieldKeyboardType: UIKeyboardType?
    /// Number pad key currently held down (drawn gray, like the system pad).
    private weak var numpadPressedKey: KeyButton?
    private var shiftState: ShiftState = .off
    private var lastShiftTap = Date.distantPast
    private var lastSpaceTap = Date.distantPast

    private let telex = TelexProcessor()
    private let vni = VniProcessor()
    private let hangul = HangulComposer()
    /// Built asynchronously in viewDidLoad (word-list parsing off-main); nil
    /// while still loading - suggestion/autocorrect paths skip gracefully.
    private var corrector: VietWordCorrector?
    /// Word suggestions for the Latin languages with a list (en/de/fr/es/it/pt),
    /// built off-main for the current language; one language is kept at a time.
    private var wordSuggester: WordSuggester?
    private var wordSuggesterLang: String?
    private var wordListLoading: String?
    /// The trailing word the bar's word suggestions belong to (nil = none).
    private var enBarWord: String?

    // Japanese romaji->kana composer + kana->kanji converter, and the Chinese
    // pinyin buffer with live hanzi candidates - ports of the Android engines.
    private let romaji = RomajiKanaConverter()
    private lazy var kanjiConv = KanaKanjiConverter()
    private lazy var simplifiedPinyin = PinyinHanziConverter()
    private lazy var traditionalPinyin = PinyinHanziConverter(traditional: true)
    private var pinyinConv: PinyinHanziConverter {
        inputLang == "zh-TW" ? traditionalPinyin : simplifiedPinyin
    }
    /// Raw pinyin run shown in the field; candidates update on each letter.
    private var pinyin = ""
    private var zhCandidates: [String] = []
    /// The pinyin buffer `zhCandidates` was computed for. Candidate lookup is
    /// asynchronous now, so anything that COMMITS a candidate must first check
    /// the candidates belong to the buffer on screen (Android parity: see
    /// `zhCandidatesQuery` in TransKeyIME).
    private var zhCandidatesQuery = ""
    /// Same guard for the Japanese kana-to-kanji candidates.
    private var jaCandidatesQuery = ""
    /// Japanese conversion (space on a kana run): the field shows the
    /// highlighted candidate; space cycles, a new key / return finalizes,
    /// backspace cancels back to kana editing.
    private var jaConverting = false
    private var jaCandidates: [String] = []
    private var jaCandIdx = 0
    private var jaReading = ""
    /// The candidates currently on the bar (tap target lookup).
    private var barCandidates: [String] = []
    private var autocorrectEnabled = AppGroupStore.shared.keyboardAutocorrectEnabled

    /// Typing language (layout + composer), independent from the translate
    /// pair, persisted in the App Group. Cycled by the action-bar chip.
    private var inputLang = AppGroupStore.shared.keyboardInputLang

    /// Telex runs only when typing Vietnamese (and the master switch is on).
    /// The master switch is CACHED (refreshed in viewWillAppear alongside
    /// `inputLang` / `autocorrectEnabled`): as a computed property it hit the
    /// shared App Group UserDefaults on every keystroke, several times per key.
    private var telexEnabled = AppGroupStore.shared.keyboardTelexEnabled
    private var vietActive: Bool { (inputLang == "vi" || inputLang == "vi_vni") && telexEnabled }

    /// The Vietnamese engine for the active typing language: Telex (letters as
    /// modifiers) or VNI (digits). Every composing call site goes through this,
    /// so a second engine costs no extra branch per keystroke.
    private var viet: VietnameseComposer { inputLang == "vi_vni" ? vni : telex }

    /// Serial queue for every dictionary lookup (VI corrector, pinyin, kanji).
    /// Serial and NOT `.global` on purpose: the CJK converters open their
    /// SQLite database lazily, and two concurrent lookups would race that.
    private let lookupQueue = DispatchQueue(label: "app.transkey.keyboard.lookup")
    /// Bumped on every keystroke; a lookup answering an older keystroke is
    /// dropped rather than allowed to overwrite the bar out of order.
    private var lookupSeq = 0
    /// The queued lookup, kept so a superseded one can be CANCELLED rather
    /// than merely ignored on completion. Holding backspace fires 10 updates a
    /// second, and every one of those used to run a full dictionary scan on the
    /// serial queue before the only result anybody wanted got its turn.
    private var pendingLookup: DispatchWorkItem?

    /// Open the CJK dictionary ahead of time, on the lookup queue, when the
    /// typing language needs it. `handleSpace` and `startJaConversion` commit
    /// through `lookupQueue.sync` (they must not race the background lookups),
    /// and on a cold extension that sync would otherwise wait for a SQLite open
    /// plus a full syllable table read - a visible freeze if the user hits
    /// space before the first candidate appears. Mirrors Android's `prewarmJa`.
    private func prewarmCJK() {
        if isZh {
            let conv = pinyinConv
            lookupQueue.async { conv.ensureLoaded() }
        } else if isJa {
            let conv = kanjiConv
            lookupQueue.async { conv.ensureLoaded() }
        }
    }

    /// Run `work` on the lookup queue, replacing any lookup still waiting.
    private func scheduleLookup(_ work: @escaping () -> Void) {
        pendingLookup?.cancel()
        let item = DispatchWorkItem(block: work)
        pendingLookup = item
        lookupQueue.async(execute: item)
    }

    /// Every language the keyboard can type, offered in the typing picker.
    /// Latin languages (de/es/fr/id/it/pt) share QWERTY + the accent popup,
    /// mirroring the Android typing modes.
    static let typingLangs = ["vi", "vi_vni", "en", "ar", "zh", "zh-TW", "fr", "de", "id", "it", "ja", "ja_flick", "ko", "pt", "ru", "es", "th"]

    /// Both Japanese modes (romaji qwerty + 12-key flick) drive the SAME kana
    /// buffer + henkan, so every conversion check uses this instead of a bare
    /// `inputLang == "ja"`.
    private var isZh: Bool { inputLang == "zh" || inputLang == "zh-TW" }

    private var isJa: Bool { inputLang == "ja" || inputLang == "ja_flick" }

    // Set on every edit we make through the proxy; textDidChange uses it to
    // tell our own edits apart from an external caret move / app edit, which
    // must reset the composing word (otherwise stale state corrupts input).
    private var lastInternalEdit = Date.distantPast

    private var resultPanelVisible = false
    // Pre-action field snapshot; non-nil = the red undo chip is armed on the
    // bar. Any manual edit or field switch invalidates it (Android parity).
    private var undoSnapshot: String?
    // The text the action inserted, kept in lockstep with undoSnapshot: undo
    // deletes exactly this many characters before re-inserting the snapshot.
    private var undoReplacement: String?
    // True while we replace the field with an action result / undo, so the
    // replacement's own proxy edits don't invalidate the fresh snapshot.
    private var actionReplaceInProgress = false
    // One request at a time, mirroring Android's actionInFlight guard.
    private var actionInFlight = false
    // Non-zero while a caret walk or a replace/undo burst is still reaching
    // the host: those changes are ours, so textDidChange must not treat them
    // as an external edit. A counter because a burst can overlap a walk.
    private var ownProxyChanges = 0
    /// Input-session identity for the field actions. Bumped on any external
    /// text change, field switch or keyboard dismissal, and captured when a
    /// request goes out: without it, a result could land in a DIFFERENT field
    /// that merely happened to hold the same text as the one it was sent from.
    private var actionSeq = 0
    /// The running translate / reply / refine request. Kept so a field switch,
    /// an external edit or a dismissal can cancel it at once (Android parity:
    /// TransKeyIME.abortAction) instead of leaving the chips locked behind the
    /// processing bar until the network call times out. The clipboard flow is
    /// deliberately NOT tracked here: it never writes to the field.
    private var actionTask: Task<Void, Never>?
    private var backspaceTimer: Timer?
    /// The finger that owns the delete repeat. Cancelling by OWNER instead of
    /// by "is this touch's key still delete" is load-bearing: sliding off the
    /// delete key reassigns `TouchState.key` to the key underneath, so the lift
    /// no longer matched the delete branch and the repeat ran forever, escalating
    /// to word-deletes. Same bug and same fix as Android's `repeatPointerId`.
    private var backspaceTouch: UITouch?
    /// Hold-to-delete cadence, kept identical to Android's REPEAT_DELAY /
    /// REPEAT_INTERVAL / REPEAT_ACCEL_AFTER in GboardKeyboardView. Shared with
    /// FlickInputView so all three keyboards delete at the same rate - they
    /// used to differ (Android accelerated, QWERTY word-jumped, flick never
    /// changed), so the same 2 second hold removed wildly different amounts.
    static let backspaceFirstDelay: TimeInterval = 0.5
    static let backspaceInterval: TimeInterval = 0.1
    static let backspaceAccelAfter = 12

    private let api = APIClient()

    // MARK: - UI elements

    private var heightConstraint: NSLayoutConstraint!
    private var mainStack: UIStackView!
    private var topBar: UIView!
    private var barLogoButton: UIButton!
    private var barContentStack: UIStackView!
    private var keyArea: KeyAreaView!
    private var keyButtons: [KeyButton] = []
    /// The Japanese 12-key flick grid, overlaid on keyArea while inputLang ==
    /// "ja_flick" (hidden otherwise). Created lazily, reuses the same kana
    /// buffer + henkan as the romaji path.
    private var flickView: FlickInputView?
    /// The emoji picker, overlaid above the flick grid when its ☺ key is
    /// tapped (flick mode only for now). nil = not showing.
    private var emojiPanel: EmojiPanelView?
    private let keyPreview = UIView()
    private let keyPreviewLabel = UILabel()
    private var backspaceTicks = 0

    // Central touch tracking: keys are passive visuals and KeyAreaView routes
    // raw touches here, which is how slide-between-keys, multi-touch rollover
    // and long-press variants can match the system keyboard exactly.
    fileprivate final class TouchState {
        enum Mode { case normal, spaceCursor, variants }
        var key: KeyButton?
        var mode: Mode = .normal
        var consumed = false
        var returnLayer: Layer?
        var longPressTimer: Timer?
        var spacePanX: CGFloat = 0
    }
    private var touchStates: [UITouch: TouchState] = [:]

    private var variantPopup: UIView?
    private var variantOptionLabels: [UILabel] = []
    private var variantOptions: [String] = []
    private var variantSelectedIndex = 0
    private var langPicker: LanguagePairPickerView?
    private var clipPanel: UIView?
    // Translated text currently shown in the clipboard panel, so the panel's
    // Copy button can put it back on the pasteboard.
    private var clipPanelText = ""
    // First-run guide overlay (explains the action chips), shown once.
    private var guidePanel: UIView?

    private var resultPanel: UIView!
    private var resultErrorLabel: UILabel!
    private var upgradeBtn: UIButton!
    /// Where the error panel's single button goes: the paywall for a quota
    /// hit, the app itself to log in (set by `showResultAction`).
    private var upgradeBtnURL = "transkey://upgrade"

    // MARK: - Metrics (Apple system keyboard; compact values in landscape)

    private let barHeight: CGFloat = 44
    private let resultPanelHeight: CGFloat = 120
    private let keyHGap: CGFloat = 6
    private let sideMargin: CGFloat = 3
    private var rowTopInset: CGFloat = 6
    private var rowVGap: CGFloat = 12
    private var keyHeight: CGFloat = 42
    private var keyAreaHeight: CGFloat = 216
    private var keyAreaHeightConstraint: NSLayoutConstraint!

    /// The system keyboard is shorter in landscape; mirror that. Row count
    /// follows the layout (Thai has 4 character rows like the system Thai
    /// keyboard, so the whole keyboard grows).
    private func applyMetrics() {
        let landscape = view.bounds.width > 480
        keyHeight = landscape ? 33 : 42
        rowVGap = landscape ? 7 : 12
        rowTopInset = landscape ? 4 : 6
        var bottomInset: CGFloat = 6
        if layer == .numpad {
            // Measured on the iOS 27 system number pad (portrait): 50pt keys,
            // 6pt gaps, 7pt top inset; its last row ends 4pt above the
            // system strip that holds the globe, so ours does too.
            keyHeight = landscape ? 38 : 50
            rowVGap = landscape ? 5 : 6
            rowTopInset = landscape ? 4 : 7
            bottomInset = 4
        }
        let numRows = CGFloat(activeCharRows().count + 1)
        keyAreaHeight = rowTopInset + keyHeight * numRows + rowVGap * (numRows - 1) + bottomInset
        if keyAreaHeightConstraint.constant != keyAreaHeight {
            keyAreaHeightConstraint.constant = keyAreaHeight
            updateHeight()
        }
    }

    // MARK: - Colors (match the system keyboard in light and dark)

    private let kbBackground = UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.17, green: 0.17, blue: 0.18, alpha: 1.0)
            : UIColor(red: 0.82, green: 0.84, blue: 0.86, alpha: 1.0)
    }
    private let keyFill = UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.42, green: 0.42, blue: 0.43, alpha: 1.0)
            : UIColor.white
    }
    private let specialKeyFill = UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.27, green: 0.27, blue: 0.29, alpha: 1.0)
            : UIColor(red: 0.67, green: 0.70, blue: 0.74, alpha: 1.0)
    }
    private let primaryColor = UIColor(red: 0.42, green: 0.39, blue: 1.0, alpha: 1.0)
    // Number pad colors sampled from the iOS 27 system pad in dark mode
    // (keys rgb 86,87,86 on rgb 55,55,55); light mode keeps the white keys.
    private let numpadBackground = UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.216, green: 0.216, blue: 0.216, alpha: 1.0)
            : UIColor(red: 0.82, green: 0.84, blue: 0.86, alpha: 1.0)
    }
    private let numpadKeyFill = UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.337, green: 0.341, blue: 0.337, alpha: 1.0)
            : UIColor.white
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        // Build the Vietnamese corrector off-main: its init parses two bundled
        // word lists (~7k lines) and used to run lazily on the FIRST Vietnamese
        // keystroke, janking it. Suggestions simply stay off until it lands.
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let built = VietWordCorrector()
            DispatchQueue.main.async {
                self?.corrector = built
                self?.updateSuggestionBar()
            }
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if heightConstraint == nil {
            heightConstraint = view.heightAnchor.constraint(equalToConstant: totalHeight)
            heightConstraint.priority = UILayoutPriority(999)
            heightConstraint.isActive = true
        }
        // The app (or a previous keyboard session) may have changed languages
        // or settings while we were away; re-read and rebuild.
        autocorrectEnabled = AppGroupStore.shared.keyboardAutocorrectEnabled
        telexEnabled = AppGroupStore.shared.keyboardTelexEnabled
        prewarmCJK()
        // Strict Telex by default (Android parity): the ie/ye/ue auto-rime is
        // the ONLY no-trigger-key transform and must stay opt-in behind the
        // autocorrect setting — unwired it defaults true and rewrites plain
        // letters ("vien" -> "viên", English "friend" -> "friênd").
        telex.autoRime = autocorrectEnabled
        inputLang = AppGroupStore.shared.keyboardInputLang
        if !Self.typingLangs.contains(inputLang) {
            inputLang = "vi"
        }
        // Numeric fields open on a digits layer, everything else on letters.
        fieldKeyboardType = textDocumentProxy.keyboardType ?? .default
        layer = Self.numericLayer(for: fieldKeyboardType) ?? .letters
        shiftState = .off
        rebuildKeys()
        maybeAutoShift()
        updateSuggestionBar()
    }

    /// The layer the system keyboard shows for a digit field, nil for any
    /// other field. Digit-only types get the 3x4 number pad; numbers-and-
    /// punctuation gets the numbers layer of the full keyboard, as on iPhone
    /// (Android parity: TransKeyIME.isNumericClass shows its numpad).
    private static func numericLayer(for type: UIKeyboardType?) -> Layer? {
        switch type ?? .default {
        case .numberPad, .decimalPad, .phonePad, .asciiCapableNumberPad:
            return .numpad
        case .numbersAndPunctuation:
            return .numbers
        default:
            return nil
        }
    }

    /// The keyboard stays on screen when focus moves to another field, so
    /// viewWillAppear does not run again; re-match the layer here when the
    /// field's keyboard type changed. Only a type CHANGE switches the layer,
    /// so a caret move never undoes the user's own ?123 / ABC choice.
    private func syncLayerToField() {
        let type = textDocumentProxy.keyboardType ?? .default
        guard type != fieldKeyboardType else { return }
        let wasNumeric = Self.numericLayer(for: fieldKeyboardType) != nil
        fieldKeyboardType = type
        let target: Layer
        if let numeric = Self.numericLayer(for: type) {
            target = numeric
        } else if wasNumeric && (layer == .numbers || layer == .numpad) {
            target = .letters // leaving a numeric field drops back to letters
        } else {
            return
        }
        // The number pad is rebuilt even when already shown: its decimal key
        // depends on the field type (numberPad -> decimalPad keeps the layer).
        guard target != layer || target == .numpad else { return }
        commitComposing()
        layer = target
        shiftState = .off
        rebuildKeys()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // App Store Guideline 4.4.1: the keyboard must type without Full Access.
        // All input (layouts, Telex, candidates) runs on-device, so we never
        // block the keys. Only the network action chips (Translate / Reply /
        // Refine) require Full Access; showActionBar() swaps them for an inline
        // "Enable Full Access" hint when it is off.
        maybeShowGuide()
        // Tell the host app the keyboard is alive. iOS gives the app no way to
        // ask whether its keyboard is enabled, so without this the setup screen
        // can only ever say "not checked". Writing to the shared container is
        // itself the proof: it only succeeds with Full Access granted.
        AppGroupStore.shared.markKeyboardAlive(fullAccess: hasFullAccess)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        cancelAllGestures()
        actionSeq &+= 1 // any in-flight action result is no longer applicable
        abortFieldAction()
    }

    deinit {
        backspaceTimer?.invalidate()
        touchStates.values.forEach { $0.longPressTimer?.invalidate() }
    }

    /// Drop every in-flight touch gesture. The system does not reliably send
    /// touchesCancelled when the keyboard is dismissed or the user switches
    /// keyboards mid-press, which left a held backspace repeating, a variant
    /// popup stuck on screen, and UITouch objects retained in `touchStates`.
    private func cancelAllGestures() {
        backspaceTimer?.invalidate()
        backspaceTimer = nil
        backspaceTicks = 0
        // The JA flick grid owns a separate delete-repeat timer and survives
        // keyboard dismissal (we keep the view), so it needs cancelling too.
        flickView?.cancelAllGestures()
        for st in touchStates.values {
            st.longPressTimer?.invalidate()
            if st.mode == .variants { dismissVariantPopup() }
        }
        touchStates.removeAll()
        keyArea.alpha = 1.0
        hideKeyPreview()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        applyMetrics()
        layoutKeys()
    }

    private var totalHeight: CGFloat {
        (layer == .numpad ? 0 : barHeight) + (resultPanelVisible ? resultPanelHeight : 0) + keyAreaHeight
    }

    private func updateHeight() {
        heightConstraint?.constant = totalHeight
    }

    // MARK: - Text change tracking

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        // Our own proxy edits also land here; only an external change (caret
        // move, app rewrote the field) may reset the composing word.
        if ownProxyChanges == 0, Date().timeIntervalSince(lastInternalEdit) > 0.15,
           !caretStillAtOwnReplacement() {
            telex.reset()
            vni.reset()
            hangul.reset()
            romaji.reset()
            endJaConversion()
            pinyin = ""
            zhCandidates = []; zhCandidatesQuery = ""; jaCandidatesQuery = ""
            undoSnapshot = nil   // field switch / external edit drops the undo
            undoReplacement = nil
            actionSeq &+= 1      // and invalidates any in-flight action result
            abortFieldAction()
            syncLayerToField()   // a field switch may need the numbers layer
            maybeAutoShift()
            updateSuggestionBar()
        }
    }

    /// True while the undo chip is armed and the caret still sits right after
    /// the text the action inserted. The host keeps delivering the replace
    /// burst's textDidChange callbacks for seconds after the field already
    /// shows the result; none of them is the user moving away, so they must
    /// not drop the undo. A real caret move or app edit breaks this check.
    private func caretStillAtOwnReplacement() -> Bool {
        guard undoSnapshot != nil, let inserted = undoReplacement else { return false }
        let marker = inserted.trimmingCharacters(in: .whitespacesAndNewlines).suffix(8)
        guard !marker.isEmpty else { return false }
        let before = (textDocumentProxy.documentContextBeforeInput ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return before.hasSuffix(marker)
    }

    private func noteInternalEdit() {
        lastInternalEdit = Date()
        guard !actionReplaceInProgress else { return }
        // Any manual edit invalidates the post-action undo snapshot, exactly
        // like Android: the red chip disappears once the user types again.
        if undoSnapshot != nil {
            undoSnapshot = nil
            undoReplacement = nil
            showActionBar()
        }
        // The error banner also clears on the next keypress (Android parity).
        if resultPanelVisible {
            closeResultTapped()
        }
    }

    /// Instruction shown when a user taps the "Enable Full Access" hint chip
    /// that replaces the network action chips while Full Access is off. Reuses
    /// the reading panel (on-device, no network) so it works without access.
    @objc private func fullAccessHintTapped() {
        commitComposing()
        showClipboardPanel(translated: KB.t("fullAccessInfo"), title: KB.t("enableFullAccess"))
    }

    // MARK: - UI setup

    private func setupUI() {
        view.backgroundColor = kbBackground

        mainStack = UIStackView()
        mainStack.axis = .vertical
        mainStack.spacing = 0
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(mainStack)

        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: view.topAnchor),
            mainStack.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            mainStack.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            mainStack.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])

        setupTopBar()
        setupResultPanel()

        keyArea = KeyAreaView()
        keyArea.owner = self
        keyArea.isMultipleTouchEnabled = true
        keyArea.backgroundColor = .clear
        keyArea.translatesAutoresizingMaskIntoConstraints = false
        keyAreaHeightConstraint = keyArea.heightAnchor.constraint(equalToConstant: keyAreaHeight)
        keyAreaHeightConstraint.isActive = true
        mainStack.addArrangedSubview(keyArea)

        setupKeyPreview()
        rebuildKeys()
    }

    /// The magnified-character balloon shown while a key is pressed, like the
    /// system keyboard. One reusable view; extensions cannot draw outside
    /// their own bounds, so for the top key row it overlaps the suggestion bar.
    private func setupKeyPreview() {
        keyPreview.backgroundColor = keyFill
        keyPreview.layer.cornerRadius = 8
        keyPreview.layer.shadowColor = UIColor.black.cgColor
        keyPreview.layer.shadowOpacity = 0.25
        keyPreview.layer.shadowOffset = CGSize(width: 0, height: 1)
        keyPreview.layer.shadowRadius = 4
        keyPreview.isHidden = true
        keyPreview.isUserInteractionEnabled = false
        keyPreviewLabel.font = .systemFont(ofSize: 34)
        keyPreviewLabel.textColor = .label
        keyPreviewLabel.textAlignment = .center
        keyPreviewLabel.adjustsFontSizeToFitWidth = true
        keyPreview.addSubview(keyPreviewLabel)
        view.addSubview(keyPreview)
    }

    private func showKeyPreview(for btn: KeyButton) {
        // The system number pad shows no balloon; the pressed key turns gray.
        if layer == .numpad {
            numpadPressedKey = btn
            styleNumpadKeys()
            return
        }
        guard case .char = btn.keyType, let text = btn.title(for: .normal) else { return }
        let f = view.convert(btn.frame, from: keyArea)
        let w = max(f.width * 1.55, 46)
        let h = f.height * 1.45
        var x = f.midX - w / 2
        x = max(2, min(x, view.bounds.width - w - 2))
        keyPreview.frame = CGRect(x: x, y: max(2, f.minY - h + 6), width: w, height: h)
        keyPreviewLabel.frame = keyPreview.bounds
        keyPreviewLabel.text = text
        view.bringSubviewToFront(keyPreview)
        keyPreview.isHidden = false
    }

    private func hideKeyPreview() {
        keyPreview.isHidden = true
        if numpadPressedKey != nil {
            numpadPressedKey = nil
            if layer == .numpad { styleNumpadKeys() }
        }
    }

    // MARK: - Top bar (QuickType-style suggestions + TransKey actions)

    private func setupTopBar() {
        topBar = UIView()
        topBar.backgroundColor = .clear
        topBar.translatesAutoresizingMaskIntoConstraints = false
        topBar.heightAnchor.constraint(equalToConstant: barHeight).isActive = true

        barLogoButton = UIButton(type: .system)
        barLogoButton.setImage(UIImage(systemName: "sparkles"), for: .normal)
        barLogoButton.tintColor = primaryColor
        barLogoButton.addTarget(self, action: #selector(barLogoTapped), for: .touchUpInside)
        barLogoButton.translatesAutoresizingMaskIntoConstraints = false
        topBar.addSubview(barLogoButton)

        barContentStack = UIStackView()
        barContentStack.axis = .horizontal
        barContentStack.distribution = .fillEqually
        barContentStack.spacing = 1
        barContentStack.translatesAutoresizingMaskIntoConstraints = false
        topBar.addSubview(barContentStack)

        NSLayoutConstraint.activate([
            barLogoButton.leadingAnchor.constraint(equalTo: topBar.leadingAnchor, constant: 4),
            barLogoButton.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            barLogoButton.widthAnchor.constraint(equalToConstant: 40),
            barLogoButton.heightAnchor.constraint(equalToConstant: 36),
            barContentStack.leadingAnchor.constraint(equalTo: barLogoButton.trailingAnchor, constant: 2),
            barContentStack.trailingAnchor.constraint(equalTo: topBar.trailingAnchor, constant: -4),
            barContentStack.topAnchor.constraint(equalTo: topBar.topAnchor, constant: 4),
            barContentStack.bottomAnchor.constraint(equalTo: topBar.bottomAnchor, constant: -4),
        ])

        mainStack.addArrangedSubview(topBar)
        updateSuggestionBar()
    }

    /// The sparkles brand button opens the host app.
    @objc private func barLogoTapped() {
        openHostApp("transkey://")
    }

    /// Non-nil only while the bar currently shows the idle action chips;
    /// encodes every input showActionBar renders from, so an unchanged bar
    /// is not rebuilt on every keystroke. Any other bar mode goes through
    /// clearBarContent, which resets it and forces the next rebuild.
    private var actionBarSignature: String?

    private func clearBarContent() {
        actionBarSignature = nil
        barItemsSignature = nil
        barContentStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        // Suggestion/candidate modes need full-height stretching; action-bar
        // mode overrides to .center so the pills hug their content.
        barContentStack.alignment = .fill
    }

    /// What tapping a bar item means right now.
    private enum BarItemAction { case suggestion, candidate }

    /// Pooled bar buttons. The bar used to allocate a fresh UIButton per item
    /// on EVERY keystroke and throw the previous ones away; inside a keyboard
    /// extension (jetsam around 40-60 MB) that churn is both an allocation
    /// stream and a layout pass on the typing hot path.
    private var barItemButtons: [UIButton] = []
    private var barItemAction: BarItemAction = .suggestion
    /// Signature of the rendered items, so an identical refresh is a no-op -
    /// the same guard `showActionBar` already had for the idle chips.
    private var barItemsSignature: String?

    /// Render the suggestion / candidate bar, reusing the pooled buttons.
    private func renderBarItems(
        _ titles: [String],
        action: BarItemAction,
        highlight: Int = -1,
        verbatimFirst: Bool = false,
        distribution: UIStackView.Distribution
    ) {
        let signature = "\(action)|\(highlight)|\(verbatimFirst)|"
            + titles.joined(separator: "\u{1}")
        if barItemsSignature == signature { return }
        barItemsSignature = signature
        actionBarSignature = nil
        barItemAction = action
        barContentStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        barContentStack.alignment = .fill
        barContentStack.distribution = distribution
        barContentStack.spacing = 1
        while barItemButtons.count < titles.count {
            let b = UIButton(type: .system)
            b.addTarget(self, action: #selector(barItemTapped(_:)), for: .touchUpInside)
            barItemButtons.append(b)
        }
        for (i, title) in titles.enumerated() {
            let b = barItemButtons[i]
            b.tag = i
            b.setTitle(title, for: .normal)
            switch action {
            case .suggestion:
                let verbatim = verbatimFirst && i == 0
                b.titleLabel?.font = .systemFont(ofSize: 15, weight: verbatim ? .regular : .medium)
                b.setTitleColor(.label, for: .normal)
            case .candidate:
                b.titleLabel?.font = .systemFont(ofSize: 17, weight: i == highlight ? .semibold : .regular)
                b.setTitleColor(i == highlight ? primaryColor : .label, for: .normal)
            }
            barContentStack.addArrangedSubview(b)
        }
    }

    @objc private func barItemTapped(_ sender: UIButton) {
        switch barItemAction {
        case .suggestion: suggestionTapped(sender)
        case .candidate: candidateTapped(sender)
        }
    }

    /// Feature chips shown whenever the bar is idle - gradient pills up
    /// front like the Android suggestion strip, sized to their content so
    /// labels never get squeezed. Order: language pair first, then the
    /// action chips. Entitlement gating mirrors Android actionModes():
    /// Reply REPLACES Translate for entitled users; Refine is paid-only
    /// and hidden (not greyed) for free users.
    private func showActionBar() {
        let store = AppGroupStore.shared
        // Skip the rebuild when the bar already shows exactly these chips -
        // updateSuggestionBar lands here after EVERY keystroke while idle,
        // and recreating 4-6 buttons per key press is pointless churn.
        let signature = [
            hasFullAccess ? "1" : "0",
            store.sourceLang, store.targetLang,
            store.featureReply ? "1" : "0",
            store.featureRefine ? "1" : "0",
            inputLangChipLabel,
            undoSnapshot != nil ? "1" : "0",
            KB.lang,   // chip titles are localized; app UI-language change must rebuild
        ].joined(separator: "|")
        if actionBarSignature == signature { return }
        clearBarContent()
        // .equalSpacing keeps every chip at its intrinsic size (the lang pills stay
        // visibly smaller than the action chips, unlike .fillProportionally which
        // let the wide "Auto→VI" pill eat the row) AND inserts EQUAL gaps between
        // all of them, so the bar stays balanced - including a free account that
        // only has two action chips (Trả lời + Dịch, no paid Trau chuốt). An
        // earlier attempt with manual flexible spacers under .fill failed: equal
        // priority spacers don't split evenly (one ate all the slack, the rest
        // collapsed), leaving the chips bunched left with a void on the right.
        barContentStack.distribution = .equalSpacing
        barContentStack.alignment = .center
        barContentStack.spacing = 5
        let pairTitle = "\(Self.shortLang(store.sourceLang))→\(Self.shortLang(store.targetLang))"
        // App Store Guideline 4.4.1: Translate / Reply / Refine all hit the
        // network (and the clipboard), which a keyboard extension can only do
        // with Full Access. The keys themselves type fine without it, so when
        // Full Access is off we swap the action chips for a single hint chip
        // that explains how to turn them on - the keyboard stays fully usable.
        // .equalSpacing distributes the gaps for us; the first arranged subview
        // pins to the leading edge and the last to the trailing edge, so the lang
        // pills bracket the bar and the action chips spread evenly between them.
        if hasFullAccess {
            barContentStack.addArrangedSubview(langChip(pairTitle, #selector(langPairTapped)))
            // "Trả lời" = COMPOSE: replace the field in place (undo pill arms).
            // Kept on the LEFT - the less time-critical action (compose a reply,
            // then send). Free runs the plain translate flow; entitled accounts
            // run the context-aware reply flow - same button, plan decides the
            // engine (user decision 2026-06-13, intentionally diverges from the
            // Android strip where Reply replaces Translate).
            let replySelector = store.featureReply
                ? #selector(replyTapped)
                : #selector(translateTapped)
            barContentStack.addArrangedSubview(gradientChip(KB.t("reply"), replySelector, enabled: true))
            if store.featureRefine {
                barContentStack.addArrangedSubview(gradientChip(KB.t("refine"), #selector(refineTapped), enabled: true))
            }
            // "Dịch" = READ the conversation: translate whatever the user copied
            // and show it in a panel over the keys. Last action chip, kept on the
            // RIGHT (by the typing-lang pill) so the copy -> Dịch flow is an easy
            // right-thumb reach (user request 2026-06-22). Needs Full Access.
            barContentStack.addArrangedSubview(
                gradientChip(KB.t("translate"), #selector(clipboardTranslateTapped), enabled: true))
        } else {
            barContentStack.addArrangedSubview(
                langChip("🔒 " + KB.t("enableFullAccess"), #selector(fullAccessHintTapped)))
        }
        barContentStack.addArrangedSubview(langChip(inputLangChipLabel, #selector(inputLangPickTapped)))
        if undoSnapshot != nil {
            barContentStack.addArrangedSubview(undoChip())
        }
        // Mark the bar as up to date ONLY after the chips are in place;
        // clearBarContent (any other bar mode) resets this to force a rebuild.
        actionBarSignature = signature
    }

    /// Solid red undo pill at the far right of the chips, same as the Android
    /// strip: red (not the brand gradient) so it clearly reads "revert", and
    /// only present while a whole-field replace can still be undone.
    private func undoChip() -> UIButton {
        let btn = UIButton(type: .system)
        btn.setTitle("↶", for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 18, weight: .bold)
        btn.setTitleColor(.white, for: .normal)
        btn.backgroundColor = .systemRed
        btn.layer.cornerRadius = 15
        btn.contentEdgeInsets = UIEdgeInsets(top: 4, left: 11, bottom: 4, right: 11)
        btn.setContentCompressionResistancePriority(.required, for: .horizontal)
        btn.accessibilityLabel = KB.t("undo")
        btn.addTarget(self, action: #selector(undoTapped), for: .touchUpInside)
        return btn
    }

    /// While a translate/reply/refine request is in flight the chips give way
    /// to a spinner on the bar (the Android strip shows "Đang xử lý" the same
    /// way); showActionBar() restores the chips when the request settles.
    private func showBarProcessing() {
        clearBarContent()
        barContentStack.distribution = .fill
        barContentStack.spacing = 8
        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.color = primaryColor
        spinner.startAnimating()
        let label = UILabel()
        label.text = KB.t("processing")
        label.font = .systemFont(ofSize: 14, weight: .medium)
        label.textColor = .secondaryLabel
        barContentStack.addArrangedSubview(spinner)
        barContentStack.addArrangedSubview(label)
        barContentStack.addArrangedSubview(UIView())
    }

    private static func shortLang(_ code: String) -> String {
        code == "auto" ? "Auto" : code.uppercased()
    }

    private func gradientChip(_ title: String, _ action: Selector, enabled: Bool) -> UIButton {
        let btn = GradientPillButton(type: .custom)
        btn.setTitle(title, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        btn.setTitleColor(.white, for: .normal)
        btn.contentEdgeInsets = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
        shrinkTitleToFit(btn)
        btn.isEnabled = enabled
        btn.alpha = enabled ? 1.0 : 0.45
        btn.addTarget(self, action: action, for: .touchUpInside)
        return btn
    }

    private func langChip(_ title: String, _ action: Selector) -> UIButton {
        // Quieter than the gradient action chips: smaller font + tighter
        // padding so the pair/typing-lang pills don't crowd the bar.
        let btn = UIButton(type: .system)
        btn.setTitle(title, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 12, weight: .semibold)
        btn.setTitleColor(.label, for: .normal)
        btn.backgroundColor = .tertiarySystemFill
        btn.layer.cornerRadius = 13
        btn.contentEdgeInsets = UIEdgeInsets(top: 5, left: 9, bottom: 5, right: 9)
        shrinkTitleToFit(btn)
        btn.addTarget(self, action: action, for: .touchUpInside)
        return btn
    }

    /// When the undo chip joins the bar the chips get squeezed; shrink the
    /// label instead of ellipsizing it (same as the Android strip's
    /// auto-shrinking chip text).
    private func shrinkTitleToFit(_ btn: UIButton) {
        btn.titleLabel?.adjustsFontSizeToFitWidth = true
        btn.titleLabel?.minimumScaleFactor = 0.65
        btn.titleLabel?.lineBreakMode = .byClipping
        btn.titleLabel?.baselineAdjustment = .alignCenters
    }

    /// The source→target pill: open/close the language pair picker, overlaid
    /// on the key area like a settings panel.
    @objc private func langPairTapped() {
        commitComposing()
        if langPicker != nil {
            dismissLangPicker()
            return
        }
        // Entitled accounts get the [Dịch | Trả lời] scope segment so the
        // reply pair can be set independently of the read/translate pair. The
        // chip label keeps showing the TRANSLATE pair only, so the reply pair
        // deliberately stays out of actionBarSignature.
        let picker = LanguagePairPickerView(
            mode: .pair,
            showsReplyOption: AppGroupStore.shared.featureReply
        )
        picker.translatesAutoresizingMaskIntoConstraints = false
        picker.onDone = { [weak self] in self?.dismissLangPicker() }
        picker.onChanged = { [weak self] in self?.showActionBar() }
        view.addSubview(picker)
        NSLayoutConstraint.activate([
            picker.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            picker.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            picker.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            picker.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        langPicker = picker
    }

    private func dismissLangPicker() {
        langPicker?.removeFromSuperview()
        langPicker = nil
    }

    /// Reading panel over the key area for clipboard translations (same
    /// overlay geometry as the language pickers). The text is selectable so
    /// a fragment can be copied; ✕ returns to the keys.
    private func showClipboardPanel(
        translated: String,
        title customTitle: String? = nil,
        scamTitle: String? = nil,
        scamDetail: String? = nil,
        scamHigh: Bool = false
    ) {
        dismissClipboardPanel()
        dismissLangPicker()

        let panel = UIView()
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.backgroundColor = .systemGroupedBackground

        let title = UILabel()
        title.text = customTitle ?? KB.t("translation")
        title.font = .systemFont(ofSize: 14, weight: .semibold)
        title.textColor = .secondaryLabel
        title.translatesAutoresizingMaskIntoConstraints = false

        let close = UIButton(type: .system)
        close.setTitle("✕", for: .normal)
        close.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        close.setTitleColor(.secondaryLabel, for: .normal)
        close.accessibilityLabel = KB.t("close")
        close.addTarget(self, action: #selector(clipboardPanelCloseTapped), for: .touchUpInside)
        close.translatesAutoresizingMaskIntoConstraints = false

        // Copy the translation back onto the pasteboard (the panel reads what the
        // user copied; this puts the RESULT there so they can paste it). Brand
        // accent so it reads as the panel's primary action. Sits left of ✕.
        clipPanelText = translated
        let copy = UIButton(type: .system)
        copy.setTitle(KB.t("copy"), for: .normal)
        copy.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        copy.setTitleColor(primaryColor, for: .normal)
        copy.addTarget(self, action: #selector(clipboardPanelCopyTapped(_:)), for: .touchUpInside)
        copy.translatesAutoresizingMaskIntoConstraints = false

        let textView = UITextView()
        textView.isEditable = false
        textView.isSelectable = true
        textView.text = translated
        textView.font = .systemFont(ofSize: 16)
        textView.textColor = .label
        textView.backgroundColor = .secondarySystemGroupedBackground
        textView.layer.cornerRadius = 12
        textView.textContainerInset = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        textView.translatesAutoresizingMaskIntoConstraints = false

        // Optional fraud-warning banner between the title bar and the text.
        let scamBanner: UIView? = scamTitle.map { t in
            let accent: UIColor = scamHigh
                ? UIColor(red: 1.0, green: 0.42, blue: 0.42, alpha: 1.0)   // #FF6B6B
                : UIColor(red: 0.96, green: 0.62, blue: 0.07, alpha: 1.0)  // #F59E0B
            let box = UIView()
            box.translatesAutoresizingMaskIntoConstraints = false
            box.backgroundColor = accent.withAlphaComponent(0.12)
            box.layer.cornerRadius = 10
            let titleLbl = UILabel()
            titleLbl.text = "🛡 " + t
            titleLbl.font = .systemFont(ofSize: 13, weight: .semibold)
            titleLbl.textColor = accent
            titleLbl.numberOfLines = 0
            titleLbl.translatesAutoresizingMaskIntoConstraints = false
            let stack = UIStackView(arrangedSubviews: [titleLbl])
            stack.axis = .vertical
            stack.spacing = 2
            stack.translatesAutoresizingMaskIntoConstraints = false
            if let detail = scamDetail, !detail.isEmpty {
                let detailLbl = UILabel()
                detailLbl.text = detail
                detailLbl.font = .systemFont(ofSize: 12)
                detailLbl.textColor = .secondaryLabel
                detailLbl.numberOfLines = 0
                stack.addArrangedSubview(detailLbl)
            }
            box.addSubview(stack)
            NSLayoutConstraint.activate([
                stack.topAnchor.constraint(equalTo: box.topAnchor, constant: 8),
                stack.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -8),
                stack.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 12),
                stack.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -12),
            ])
            return box
        }

        panel.addSubview(title)
        panel.addSubview(close)
        panel.addSubview(copy)
        scamBanner.map { panel.addSubview($0) }
        panel.addSubview(textView)
        view.addSubview(panel)
        // textView starts below the banner when present, else below the title.
        let textTopAnchor = scamBanner?.bottomAnchor ?? title.bottomAnchor
        var constraints: [NSLayoutConstraint] = [
            panel.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            panel.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            panel.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            panel.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            title.topAnchor.constraint(equalTo: panel.topAnchor, constant: 8),
            title.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 14),

            close.centerYAnchor.constraint(equalTo: title.centerYAnchor),
            close.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -10),
            close.widthAnchor.constraint(greaterThanOrEqualToConstant: 36),
            close.heightAnchor.constraint(greaterThanOrEqualToConstant: 30),

            copy.centerYAnchor.constraint(equalTo: title.centerYAnchor),
            copy.trailingAnchor.constraint(equalTo: close.leadingAnchor, constant: -10),

            textView.topAnchor.constraint(equalTo: textTopAnchor, constant: 6),
            textView.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 10),
            textView.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -10),
            textView.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -8),
        ]
        if let banner = scamBanner {
            constraints += [
                banner.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 6),
                banner.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 10),
                banner.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -10),
            ]
        }
        NSLayoutConstraint.activate(constraints)
        clipPanel = panel
    }

    @objc private func clipboardPanelCloseTapped() {
        dismissClipboardPanel()
    }

    @objc private func clipboardPanelCopyTapped(_ sender: UIButton) {
        // Full Access is on whenever the Dịch chip (and so this panel) is
        // available, so the pasteboard write is allowed. Briefly flip the label
        // to "Copied" for feedback, then restore it.
        UIPasteboard.general.string = clipPanelText
        let original = sender.title(for: .normal)
        sender.setTitle(KB.t("copied"), for: .normal)
        sender.isEnabled = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak sender] in
            sender?.setTitle(original, for: .normal)
            sender?.isEnabled = true
        }
    }

    private func dismissClipboardPanel() {
        clipPanel?.removeFromSuperview()
        clipPanel = nil
    }

    // MARK: - First-run guide

    /// Show the action-chip guide exactly once, the first time the keyboard
    /// appears. Marks seen on first SHOW (not just on dismiss) so it appears
    /// once even if the user switches field instead of tapping "Got it".
    /// Parity with the Android keyboard's first-run guide overlay.
    private func maybeShowGuide() {
        guard !AppGroupStore.shared.keyboardGuideSeen, guidePanel == nil else { return }
        AppGroupStore.shared.keyboardGuideSeen = true
        showGuidePanel()
    }

    private func showGuidePanel() {
        dismissClipboardPanel()
        dismissLangPicker()

        let panel = UIView()
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.backgroundColor = .systemGroupedBackground

        let title = UILabel()
        title.text = KB.t("guideTitle")
        title.font = .systemFont(ofSize: 17, weight: .bold)
        title.textColor = .label
        title.numberOfLines = 0
        title.translatesAutoresizingMaskIntoConstraints = false

        let rows = UIStackView()
        rows.axis = .vertical
        rows.spacing = 12
        rows.translatesAutoresizingMaskIntoConstraints = false

        // Rows mirror the visible chips (KeyboardViewController.showActionBar):
        // "Dịch" reads the clipboard, "Trả lời" composes the field, and
        // "Trau chuốt" only appears for entitled (paid) users - so a free user
        // is never shown a chip they don't have.
        func addRow(_ label: String, _ desc: String) {
            let row = UIStackView()
            row.axis = .vertical
            row.spacing = 2
            let l = UILabel()
            l.text = label
            l.font = .systemFont(ofSize: 15, weight: .semibold)
            l.textColor = primaryColor
            let d = UILabel()
            d.text = desc
            d.font = .systemFont(ofSize: 13)
            d.textColor = .secondaryLabel
            d.numberOfLines = 0
            row.addArrangedSubview(l)
            row.addArrangedSubview(d)
            rows.addArrangedSubview(row)
        }
        addRow(KB.t("translate"), KB.t("guideClipboard"))
        addRow(KB.t("reply"), KB.t("guideReply"))
        if AppGroupStore.shared.featureRefine {
            addRow(KB.t("refine"), KB.t("guideRefine"))
        }

        let gotIt = GradientPillButton(type: .custom)
        gotIt.setTitle(KB.t("gotIt"), for: .normal)
        gotIt.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        gotIt.setTitleColor(.white, for: .normal)
        gotIt.contentEdgeInsets = UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)
        gotIt.addTarget(self, action: #selector(guideGotItTapped), for: .touchUpInside)
        gotIt.translatesAutoresizingMaskIntoConstraints = false

        panel.addSubview(title)
        panel.addSubview(rows)
        panel.addSubview(gotIt)
        view.addSubview(panel)
        NSLayoutConstraint.activate([
            panel.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            panel.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            panel.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            panel.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            title.topAnchor.constraint(equalTo: panel.topAnchor, constant: 14),
            title.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 16),
            title.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -16),

            rows.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 12),
            rows.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 16),
            rows.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -16),

            gotIt.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 16),
            gotIt.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -16),
            gotIt.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -12),
            gotIt.heightAnchor.constraint(greaterThanOrEqualToConstant: 46),
        ])
        guidePanel = panel
    }

    @objc private func guideGotItTapped() {
        dismissGuidePanel()
    }

    private func dismissGuidePanel() {
        guidePanel?.removeFromSuperview()
        guidePanel = nil
    }

    /// Open the typing-language picker (all native layouts), overlaid on the
    /// key area like the pair picker.
    @objc private func inputLangPickTapped() {
        commitComposing()
        dismissEmojiPanel()
        if langPicker != nil {
            dismissLangPicker()
            return
        }
        let picker = LanguagePairPickerView(mode: .typing(current: inputLang))
        picker.translatesAutoresizingMaskIntoConstraints = false
        picker.onDone = { [weak self] in self?.dismissLangPicker() }
        picker.onTypingPicked = { [weak self] code in
            guard let self else { return }
            self.inputLang = code
            AppGroupStore.shared.keyboardInputLang = code
            self.prewarmCJK()
            self.shiftState = .off
            self.layer = .letters
            self.dismissLangPicker()
            self.rebuildKeys()
            self.updateSuggestionBar()
        }
        view.addSubview(picker)
        NSLayoutConstraint.activate([
            picker.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            picker.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            picker.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            picker.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        langPicker = picker
    }

    /// QuickType-style bar while composing (verbatim word + corrections);
    /// CJK candidates while a pinyin/kana run is open; feature chips whenever
    /// idle, like the Android strip.
    private func updateSuggestionBar() {
        // Every dictionary lookup below is asynchronous, so each keystroke
        // takes a token; a result whose token is stale (the user typed on) is
        // dropped instead of overwriting the bar with an older word's answer.
        lookupSeq &+= 1
        let seq = lookupSeq

        if isZh, !pinyin.isEmpty {
            let query = pinyin
            // Show the RAW pinyin, never the previous keystroke's candidates.
            // Those belong to a shorter buffer, and leaving them on the bar
            // made them tappable (and `handleSpace`-committable) against the
            // new buffer: typing "shi", then "j", then space committed the
            // hanzi for "shi". Android guards the same way via
            // `zhCandidatesQuery` in TransKeyIME.
            if zhCandidatesQuery != query {
                zhCandidates = []; zhCandidatesQuery = ""; jaCandidatesQuery = ""
                showCandidates([query])
            }
            // Touch the lazy var HERE, on the main thread: initialising it from
            // the lookup queue would race the main thread doing the same.
            let conv = pinyinConv
            let language = inputLang
            scheduleLookup { [weak self] in
                let cands = conv.convert(query)
                DispatchQueue.main.async {
                    guard let self, seq == self.lookupSeq,
                          self.inputLang == language, self.pinyin == query else { return }
                    self.zhCandidates = cands
                    self.zhCandidatesQuery = query
                    self.showCandidates(cands.isEmpty ? [query] : cands)
                }
            }
            return
        }
        if isJa {
            if jaConverting {
                showCandidates(jaCandidates, highlight: jaCandIdx)
                return
            }
            if romaji.hasComposingText {
                // Live candidates for the current kana run (Apple QuickType
                // style); space still drives the classic henkan cycle.
                let reading = romaji.composingText
                // Only fall back to the bare reading when the candidates on
                // screen belong to a DIFFERENT reading; otherwise every JA
                // keystroke repainted reading-only and then swapped to
                // candidates a queue hop later, a visible flicker.
                if jaCandidatesQuery != reading {
                    jaCandidatesQuery = ""
                    showCandidates([reading])
                }
                let conv = kanjiConv
                scheduleLookup { [weak self] in
                    let cands = conv.convert(reading)
                    DispatchQueue.main.async {
                        guard let self, seq == self.lookupSeq, self.isJa, !self.jaConverting,
                              self.romaji.composingText == reading else { return }
                        self.jaCandidatesQuery = reading
                        self.showCandidates(cands.isEmpty ? [reading] : cands)
                    }
                }
                return
            }
        }
        if WordSuggester.langs.contains(inputLang) {
            updateWordBar(seq: seq)
            return
        }
        let word = viet.composingText
        guard vietActive, !word.isEmpty else {
            showActionBar()
            return
        }
        // The verbatim chip is free, so paint it right away; corrections join
        // it when the corrector (an edit-distance scan over every syllable of
        // length +/-1) comes back off-thread.
        renderBarItems(["\"\(word)\""], action: .suggestion,
                       verbatimFirst: true, distribution: .fillEqually)
        guard !viet.literalIntent, let corrector else { return }
        scheduleLookup { [weak self] in
            let sugg = corrector.suggest(word, max: 2)
            guard !sugg.isEmpty else { return }
            DispatchQueue.main.async {
                guard let self, seq == self.lookupSeq,
                      self.vietActive, self.viet.composingText == word else { return }
                self.renderBarItems(["\"\(word)\""] + sugg, action: .suggestion,
                                    verbatimFirst: true, distribution: .fillEqually)
            }
        }
    }

    /// The word list for `lang`, or nil while it loads (the bar is refreshed
    /// once it lands).
    private func wordSuggester(for lang: String) -> WordSuggester? {
        if wordSuggesterLang == lang { return wordSuggester }
        if wordListLoading != lang {
            wordListLoading = lang
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                let built = WordSuggester(lang: lang)
                DispatchQueue.main.async {
                    guard let self, self.wordListLoading == lang else { return }
                    self.wordListLoading = nil
                    self.wordSuggester = built
                    self.wordSuggesterLang = lang
                    self.updateSuggestionBar()
                }
            }
        }
        return nil
    }

    /// Word-list languages (en/de/fr/es/it/pt), QuickType layout: the word
    /// left of the caret exactly as typed, then up to two suggestions. These
    /// letters go straight into the field (no composing word), so the word is
    /// read back from the proxy. Mirrors Android TransKeyIME.refreshWordSuggestions.
    private func updateWordBar(seq: Int) {
        let proxy = textDocumentProxy
        // Never over a Reply/Refine result (its undo chip lives on the action
        // bar) or in fields that opt out of spelling help.
        let allowed = !actionInFlight && !actionReplaceInProgress && undoSnapshot == nil
            && proxy.autocorrectionType != .no
            && ![.URL, .emailAddress, .webSearch].contains(proxy.keyboardType ?? .default)
            && proxy.selectedText?.isEmpty != false
            && proxy.documentContextAfterInput?.first?.isLetter != true // mid-word
        let word = allowed ? WordSuggester.trailingWord(proxy.documentContextBeforeInput ?? "") : ""
        guard WordSuggester.isWordToken(word) else {
            enBarWord = nil
            showActionBar()
            return
        }
        enBarWord = word
        renderBarItems(["\"\(word)\""], action: .suggestion,
                       verbatimFirst: true, distribution: .fillEqually)
        let lang = inputLang
        guard let suggester = wordSuggester(for: lang) else { return }
        scheduleLookup { [weak self] in
            let more = suggester.suggest(word, max: 2)
            guard !more.isEmpty else { return }
            DispatchQueue.main.async {
                guard let self, seq == self.lookupSeq, self.inputLang == lang,
                      self.enBarWord == word else { return }
                self.renderBarItems(["\"\(word)\""] + more, action: .suggestion,
                                    verbatimFirst: true, distribution: .fillEqually)
            }
        }
    }

    /// Replace the typed word with the tapped one + a space (the verbatim chip
    /// keeps it as typed).
    private func applyWordSuggestion(_ title: String, typed: String) {
        // The field may have moved on since the bar was painted; only replace
        // when the caret still sits right after the shown word.
        guard WordSuggester.trailingWord(textDocumentProxy.documentContextBeforeInput ?? "") == typed else {
            updateSuggestionBar()
            return
        }
        let replacement = title.hasPrefix("\"") ? typed : title
        noteInternalEdit()
        for _ in 0..<typed.count {
            textDocumentProxy.deleteBackward()
        }
        textDocumentProxy.insertText(replacement + " ")
        enBarWord = nil
        playClick()
        maybeAutoShift()
        updateSuggestionBar()
    }

    @objc private func suggestionTapped(_ sender: UIButton) {
        if !viet.hasComposingText, let typed = enBarWord {
            applyWordSuggestion(sender.title(for: .normal) ?? "", typed: typed)
            return
        }
        guard viet.hasComposingText else { return }
        let raw = sender.title(for: .normal) ?? ""
        let replacement = raw.hasPrefix("\"") ? viet.composingText : raw
        replaceComposing(with: replacement + " ")
        playClick()
        maybeAutoShift()
    }

    /// CJK candidate strip: hanzi for the pinyin run, kanji surfaces for the
    /// kana run / active conversion.
    private func showCandidates(_ cands: [String], highlight: Int = -1) {
        barCandidates = cands
        renderBarItems(Array(cands.prefix(6)), action: .candidate,
                       highlight: highlight, distribution: .fillProportionally)
    }

    @objc private func candidateTapped(_ sender: UIButton) {
        guard barCandidates.indices.contains(sender.tag) else { return }
        let word = barCandidates[sender.tag]
        playClick()
        if isZh, !pinyin.isEmpty {
            commitZh(word)
            return
        }
        if isJa {
            if jaConverting {
                let shown = jaCandidates.indices.contains(jaCandIdx) ? jaCandidates[jaCandIdx] : ""
                applyComposingDiff(from: shown, to: word)
                endJaConversion()
            } else if romaji.hasComposingText {
                applyComposingDiff(from: romaji.composingText, to: word)
                romaji.reset()
            }
            updateSuggestionBar()
        }
    }

    // MARK: - Key building

    private func rebuildKeys() {
        keyButtons.forEach { $0.removeFromSuperview() }
        keyButtons = []
        // The system number pad has no suggestion bar and its own colors.
        let numpad = layer == .numpad
        if topBar.isHidden != numpad {
            topBar.isHidden = numpad
            updateHeight()
        }
        view.backgroundColor = numpad ? numpadBackground : kbBackground

        // Japanese flick: a self-contained grid replaces the QWERTY keys. A
        // numeric field still gets the numbers layer; its ABC key returns here.
        if inputLang == "ja_flick" && layer == .letters {
            showFlickKeyboard()
            keyArea.setNeedsLayout()
            view.setNeedsLayout()
            return
        }
        hideFlickKeyboard()

        if layer == .numpad {
            buildNumpadKeys()
            styleAllKeys()
            keyArea.setNeedsLayout()
            view.setNeedsLayout()
            return
        }

        for chars in activeCharRows() {
            for ch in chars {
                addKey(.char(ch))
            }
        }

        // Last-row modifier (shift / layer switch) + backspace
        switch layer {
        case .letters:
            if currentLayout.hasShift {
                addKey(.shift)
            }
        case .numbers:
            addKey(.toSymbols)
        case .symbols:
            addKey(.toNumbers)
        case .numpad:
            break // built by buildNumpadKeys
        }
        addKey(.backspace)

        // Bottom row
        addKey(layer == .letters ? .toNumbers : .toLetters)
        if needsInputModeSwitchKey {
            addKey(.globe)
        }
        if showsEmojiKey {
            addKey(.emoji)
        }
        addKey(.space)
        addKey(.ret)

        styleAllKeys()
        keyArea.setNeedsLayout()
        view.setNeedsLayout()
    }

    /// The system keyboard's emoji key, left of space. Left out of
    /// ASCII-only fields, which cannot take an emoji.
    private var showsEmojiKey: Bool {
        textDocumentProxy.keyboardType != .asciiCapable
    }

    /// Number pad keys in layout order: digits 1-9, then the bottom-left cell
    /// (globe when the system asks for one, the decimal separator on a
    /// decimalPad field), then 0 and delete. layoutNumpad relies on it.
    private func buildNumpadKeys() {
        for chars in Self.numpadRows {
            for ch in chars { addKey(.char(ch)) }
        }
        if needsInputModeSwitchKey { addKey(.globe) }
        if textDocumentProxy.keyboardType == .decimalPad {
            addKey(.char(Locale.current.decimalSeparator ?? "."))
        }
        addKey(.char("0"))
        addKey(.backspace)
    }

    private func addKey(_ type: KeyType) {
        let btn = KeyButton(type: .system)
        btn.keyType = type
        btn.layer.cornerRadius = 5
        btn.layer.shadowColor = UIColor.black.cgColor
        btn.layer.shadowOpacity = 0.30
        btn.layer.shadowOffset = CGSize(width: 0, height: 1)
        btn.layer.shadowRadius = 0
        if case .globe = type {
            // The system handler does both: tap switches keyboard, long-press
            // shows the keyboard picker (Apple's recommended wiring). The
            // globe stays a live control; KeyAreaView never sees its touches.
            btn.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        } else {
            // All other keys are passive visuals; KeyAreaView routes raw
            // touches to the controller (slide, rollover, long-press).
            btn.isUserInteractionEnabled = false
        }
        keyArea.addSubview(btn)
        keyButtons.append(btn)
    }

    private func styleAllKeys() {
        if layer == .numpad {
            styleNumpadKeys()
            return
        }
        for btn in keyButtons {
            switch btn.keyType {
            case .char(let ch):
                btn.backgroundColor = keyFill
                btn.setTitleColor(.label, for: .normal)
                btn.setImage(nil, for: .normal)
                let display: String
                if layer == .letters && currentLayout.shiftRows == nil {
                    display = shiftState == .off ? ch : ch.uppercased()
                } else {
                    display = ch
                }
                btn.setTitle(display, for: .normal)
                // Dense layouts (11-13 columns: ru/ar/th) need a smaller face;
                // digits/symbols use the same 23pt as letters, like the system.
                let dense = layer == .letters && (activeCharRows().map(\.count).max() ?? 10) > 10
                btn.titleLabel?.font = .systemFont(ofSize: dense ? 19 : 23)
            case .shift:
                btn.backgroundColor = shiftState == .off ? specialKeyFill : keyFill
                btn.setTitle(nil, for: .normal)
                let name: String
                switch shiftState {
                case .off: name = "shift"
                case .oneShot: name = "shift.fill"
                case .locked: name = "capslock.fill"
                }
                btn.setImage(UIImage(systemName: name), for: .normal)
                btn.tintColor = .label
            case .backspace:
                btn.backgroundColor = specialKeyFill
                btn.setTitle(nil, for: .normal)
                btn.setImage(UIImage(systemName: "delete.left"), for: .normal)
                btn.tintColor = .label
            case .toNumbers:
                styleLabelKey(btn, "123")
            case .toSymbols:
                styleLabelKey(btn, "#+=")
            case .toLetters:
                styleLabelKey(btn, "ABC")
            case .globe:
                btn.backgroundColor = specialKeyFill
                btn.setTitle(nil, for: .normal)
                btn.setImage(UIImage(systemName: "globe"), for: .normal)
                btn.tintColor = .label
            case .emoji:
                btn.backgroundColor = specialKeyFill
                btn.setTitle(nil, for: .normal)
                btn.setImage(UIImage(systemName: "face.smiling"), for: .normal)
                btn.tintColor = .label
            case .space:
                btn.backgroundColor = keyFill
                btn.setImage(nil, for: .normal)
                btn.setTitle(spaceLabel, for: .normal)
                btn.setTitleColor(.secondaryLabel, for: .normal)
                btn.titleLabel?.font = .systemFont(ofSize: 15)
                // Fit English language and variant names without truncation.
                btn.titleLabel?.adjustsFontSizeToFitWidth = true
                btn.titleLabel?.minimumScaleFactor = 0.75
            case .ret:
                // Action return types (go/search/send/done) get the blue fill
                // like the system keyboard.
                let type = textDocumentProxy.returnKeyType ?? .default
                let prominent: Bool
                switch type {
                case .go, .search, .send, .done: prominent = true
                default: prominent = false
                }
                btn.backgroundColor = prominent ? .systemBlue : specialKeyFill
                btn.setImage(nil, for: .normal)
                btn.setTitle(returnLabel, for: .normal)
                btn.setTitleColor(prominent ? .white : .label, for: .normal)
                btn.titleLabel?.font = .systemFont(ofSize: 16)
            }
        }
    }

    /// System number pad look: flat rounded digit keys with the letter hint
    /// under the digit; the decimal, globe and delete keys sit flat on the
    /// keyboard background with no key shape. Sizes were measured on the
    /// iOS 27 pad: digit cap height 15.5pt (22pt font), hint ~9.5pt.
    private func styleNumpadKeys() {
        let para = NSMutableParagraphStyle()
        para.alignment = .center
        para.lineSpacing = 0.5 // digit-to-hint spacing measured on the system pad
        for btn in keyButtons {
            btn.setImage(nil, for: .normal)
            btn.setTitle(nil, for: .normal)
            btn.setAttributedTitle(nil, for: .normal)
            btn.tintColor = .label
            btn.layer.shadowOpacity = 0
            btn.layer.cornerRadius = 8.5
            guard case .char(let ch) = btn.keyType, ch.first?.isNumber == true else {
                btn.backgroundColor = .clear
                switch btn.keyType {
                case .char(let sep):
                    btn.setTitle(sep, for: .normal)
                    btn.setTitleColor(.label, for: .normal)
                    btn.titleLabel?.font = .systemFont(ofSize: 24)
                case .globe:
                    btn.setImage(UIImage(systemName: "globe"), for: .normal)
                default:
                    btn.setImage(UIImage(systemName: "delete.left"), for: .normal)
                }
                continue
            }
            btn.backgroundColor = btn === numpadPressedKey ? specialKeyFill : numpadKeyFill
            let title = NSMutableAttributedString(
                string: ch,
                attributes: [
                    .font: UIFont.systemFont(ofSize: 22),
                    .foregroundColor: UIColor.label,
                    .paragraphStyle: para,
                    .baselineOffset: -1, // system pad sits 1pt lower
                ]
            )
            // 1 and 0 have no hint but keep the line, so every digit sits at
            // the same height like on the system pad.
            title.append(NSAttributedString(
                string: "\n" + (Self.numpadHints[ch] ?? " "),
                attributes: [
                    .font: UIFont.systemFont(ofSize: 9.5, weight: .semibold),
                    .foregroundColor: UIColor.label,
                    .kern: 1.6,
                    .paragraphStyle: para,
                    // Same offset on both lines: a mismatch makes the label
                    // mis-measure and clip the hint line entirely.
                    .baselineOffset: -1,
                ]
            ))
            btn.titleLabel?.numberOfLines = 2
            btn.titleLabel?.textAlignment = .center
            btn.setAttributedTitle(title, for: .normal)
        }
    }

    private func styleLabelKey(_ btn: KeyButton, _ title: String) {
        btn.backgroundColor = specialKeyFill
        btn.setImage(nil, for: .normal)
        btn.setTitle(title, for: .normal)
        btn.setTitleColor(.label, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 16)
    }

    private var spaceLabel: String {
        Self.typingLanguageNames[inputLang] ?? inputLang
    }

    /// Compact English labels distinguish script and layout variants.
    private var inputLangChipLabel: String {
        switch inputLang {
        case "ja_flick": return "Flick"
        case "vi_vni": return "VNI"
        case "zh": return "Simpl."
        case "zh-TW": return "Trad."
        default: return inputLang.uppercased()
        }
    }

    private var returnLabel: String {
        switch textDocumentProxy.returnKeyType ?? .default {
        case .go: return "go"
        case .search: return "search"
        case .send: return "send"
        case .done: return "done"
        case .next: return "next"
        default: return "return"
        }
    }

    // MARK: - Key layout (manual frames, mirrors the system keyboard)

    private func layoutKeys() {
        // The flick grid lays itself out (FlickInputView.layoutSubviews).
        if inputLang == "ja_flick" && layer == .letters { return }
        let w = keyArea.bounds.width
        guard w > 0, !keyButtons.isEmpty else { return }
        if layer == .numpad {
            layoutNumpad(width: w)
            return
        }

        let rows = activeCharRows()
        let maxCols = CGFloat(rows.map(\.count).max() ?? 10)
        let keyW = (w - sideMargin * 2 - keyHGap * (maxCols - 1)) / maxCols
        let modW = keyW * 1.4
        let lastRow = rows.count - 1
        // Arabic letters have no shift key; numbers/symbols always have the
        // #+=/123 modifier in that slot.
        let hasLeftModifier = layer != .letters || currentLayout.hasShift

        var i = 0

        func rowY(_ r: Int) -> CGFloat { rowTopInset + CGFloat(r) * (keyHeight + rowVGap) }

        for (r, chars) in rows.enumerated() {
            let count = CGFloat(chars.count)
            var cw = keyW
            var x = (w - (count * cw + (count - 1) * keyHGap)) / 2
            if r == lastRow {
                // The last character row sits between the modifier and
                // backspace. Letters: centered at standard width (z-m on the
                // system keyboard). Numbers/symbols: STRETCHED to fill the
                // span - the system keyboard's wide . , ? ! ' keys.
                let leftEdge = hasLeftModifier ? sideMargin + modW + keyHGap : sideMargin
                let rightEdge = w - sideMargin - modW - keyHGap
                let avail = rightEdge - leftEdge
                let needed = count * cw + (count - 1) * keyHGap
                if layer != .letters || needed > avail {
                    cw = (avail - keyHGap * (count - 1)) / count
                    x = leftEdge
                } else {
                    x = leftEdge + (avail - needed) / 2
                }
            }
            for _ in chars {
                keyButtons[i].frame = CGRect(x: x, y: rowY(r), width: cw, height: keyHeight)
                x += cw + keyHGap
                i += 1
            }
        }

        // Modifier (shift / #+= / 123) and backspace flank the last char row.
        let modY = rowY(lastRow)
        if hasLeftModifier {
            keyButtons[i].frame = CGRect(x: sideMargin, y: modY, width: modW, height: keyHeight)
            i += 1
        }
        keyButtons[i].frame = CGRect(x: w - sideMargin - modW, y: modY, width: modW, height: keyHeight)
        i += 1

        // Bottom row
        let by = rowY(rows.count)
        let ctrlW = keyW * 1.25
        let returnW = keyW * 2.4
        var bx = sideMargin
        keyButtons[i].frame = CGRect(x: bx, y: by, width: ctrlW, height: keyHeight) // 123/ABC
        bx += ctrlW + keyHGap
        i += 1
        if needsInputModeSwitchKey {
            keyButtons[i].frame = CGRect(x: bx, y: by, width: ctrlW, height: keyHeight) // globe
            bx += ctrlW + keyHGap
            i += 1
        }
        if showsEmojiKey {
            keyButtons[i].frame = CGRect(x: bx, y: by, width: ctrlW, height: keyHeight) // emoji
            bx += ctrlW + keyHGap
            i += 1
        }
        let spaceW = w - bx - sideMargin - returnW - keyHGap
        keyButtons[i].frame = CGRect(x: bx, y: by, width: spaceW, height: keyHeight) // space
        bx += spaceW + keyHGap
        i += 1
        keyButtons[i].frame = CGRect(x: bx, y: by, width: returnW, height: keyHeight) // return
    }

    /// Three equal columns; the bottom-left cell is shared by the globe and
    /// decimal keys when both exist and left empty when neither does.
    private func layoutNumpad(width w: CGFloat) {
        let gap: CGFloat = 6
        let margin: CGFloat = 4.5 // system pad: 4.5pt sides, 6pt between keys
        let colW = (w - margin * 2 - gap * 2) / 3
        func cell(_ r: Int, _ c: Int) -> CGRect {
            CGRect(x: margin + CGFloat(c) * (colW + gap),
                   y: rowTopInset + CGFloat(r) * (keyHeight + rowVGap),
                   width: colW, height: keyHeight)
        }
        for i in 0..<9 {
            keyButtons[i].frame = cell(i / 3, i % 3)
        }
        let leftKeys = keyButtons.count - 11 // globe and/or decimal
        let left = cell(3, 0)
        let partW = leftKeys > 0 ? (left.width - gap * CGFloat(leftKeys - 1)) / CGFloat(leftKeys) : 0
        for j in 0..<leftKeys {
            keyButtons[9 + j].frame = CGRect(
                x: left.minX + CGFloat(j) * (partW + gap), y: left.minY,
                width: partW, height: left.height
            )
        }
        keyButtons[9 + leftKeys].frame = cell(3, 1)  // 0
        keyButtons[10 + leftKeys].frame = cell(3, 2) // delete
    }

    // MARK: - Key handling (central touch routing from KeyAreaView)

    /// Expanded hit test: key rects tile the whole surface so there are no
    /// dead zones between keys; nearest center wins where expansions overlap.
    private func keyAt(_ p: CGPoint) -> KeyButton? {
        var best: KeyButton?
        var bestDist = CGFloat.greatestFiniteMagnitude
        for b in keyButtons {
            let f = b.frame.insetBy(dx: -(keyHGap / 2 + 1), dy: -(rowVGap / 2 + 1))
            guard f.contains(p) else { continue }
            let d = hypot(p.x - b.frame.midX, p.y - b.frame.midY)
            if d < bestDist { bestDist = d; best = b }
        }
        return best
    }

    /// Sliding a finger retargets only among the typing keys; control keys
    /// (shift, delete, layer switches) act on touch-down and never retarget.
    private func isSlideTarget(_ t: KeyType) -> Bool {
        switch t {
        case .char, .space, .ret: return true
        default: return false
        }
    }

    fileprivate func keysTouchesBegan(_ touches: Set<UITouch>) {
        for touch in touches {
            // Multi-touch rollover, like the system keyboard: the moment a
            // second finger lands, the letter still held by the first finger
            // is committed.
            for st in touchStates.values where st.mode == .normal && !st.consumed {
                if let k = st.key, case .char(let ch) = k.keyType {
                    st.longPressTimer?.invalidate()
                    st.consumed = true
                    handleCharacter(ch)
                }
            }

            let p = touch.location(in: keyArea)
            guard let key = keyAt(p) else { continue }
            let st = TouchState()
            st.key = key
            touchStates[touch] = st
            playClick()

            switch key.keyType {
            case .char:
                showKeyPreview(for: key)
                scheduleVariantTimer(touch, key)
            case .backspace:
                // Deletes on touch DOWN (system behavior), then repeats.
                handleBackspace()
                scheduleBackspaceRepeat(touch)
            case .shift:
                handleShift()
            case .toNumbers:
                st.returnLayer = layer
                commitComposing()
                layer = .numbers
                rebuildKeys()
                st.key = nil
            case .toSymbols:
                st.returnLayer = layer
                layer = .symbols
                rebuildKeys()
                st.key = nil
            case .toLetters:
                st.returnLayer = layer
                layer = .letters
                rebuildKeys()
                st.key = nil
            case .space:
                st.spacePanX = p.x
                scheduleSpaceCursorTimer(touch)
            case .globe, .ret, .emoji:
                break
            }
        }
    }

    fileprivate func keysTouchesMoved(_ touches: Set<UITouch>) {
        for touch in touches {
            guard let st = touchStates[touch], !st.consumed else { continue }
            let p = touch.location(in: keyArea)
            switch st.mode {
            case .spaceCursor:
                let stepWidth: CGFloat = 9
                let dx = p.x - st.spacePanX
                let steps = Int(dx / stepWidth)
                if steps != 0 {
                    noteInternalEdit()
                    textDocumentProxy.adjustTextPosition(byCharacterOffset: steps)
                    st.spacePanX += CGFloat(steps) * stepWidth
                }
            case .variants:
                updateVariantSelection(x: touch.location(in: view).x)
            case .normal:
                // A finger holding delete never retargets - control keys "act
                // on touch-down and never retarget", and letting it adopt the
                // key underneath is what made the lift both stop matching the
                // delete branch and type a stray character.
                if touch === backspaceTouch { continue }
                let newKey = keyAt(p)
                guard newKey !== st.key else { continue }
                st.longPressTimer?.invalidate()
                if let nk = newKey, isSlideTarget(nk.keyType) {
                    st.key = nk
                    if case .char = nk.keyType {
                        showKeyPreview(for: nk)
                        scheduleVariantTimer(touch, nk)
                    } else {
                        hideKeyPreview()
                    }
                } else {
                    st.key = nil
                    hideKeyPreview()
                }
            }
        }
    }

    fileprivate func keysTouchesEnded(_ touches: Set<UITouch>) {
        for touch in touches {
            guard let st = touchStates.removeValue(forKey: touch) else { continue }
            st.longPressTimer?.invalidate()
            hideKeyPreview()

            if st.mode == .variants {
                insertSelectedVariant()
                dismissVariantPopup()
                continue
            }
            if st.mode == .spaceCursor {
                keyArea.alpha = 1.0
                continue
            }
            if touch === backspaceTouch {
                stopBackspaceRepeat()
                maybeAutoShift()
                continue
            }
            guard !st.consumed, let key = st.key else { continue }
            switch key.keyType {
            case .char(let ch):
                handleCharacter(ch)
                // Touched 123/#+= then slid to a character: insert it and
                // bounce back to the layer the gesture started from, the
                // system one-symbol gesture.
                if let rl = st.returnLayer, layer != rl {
                    layer = rl
                    rebuildKeys()
                }
            case .space:
                handleSpace()
            case .ret:
                handleReturn()
            case .globe:
                advanceToNextInputMode()
            case .emoji:
                toggleEmojiPanel(backTitle: "ABC")
            default:
                break
            }
        }
    }

    fileprivate func keysTouchesCancelled(_ touches: Set<UITouch>) {
        for touch in touches {
            guard let st = touchStates.removeValue(forKey: touch) else { continue }
            st.longPressTimer?.invalidate()
            if st.mode == .variants { dismissVariantPopup() }
            if st.mode == .spaceCursor { keyArea.alpha = 1.0 }
            if touch === backspaceTouch {
                stopBackspaceRepeat()
            }
            hideKeyPreview()
        }
    }

    // MARK: - Long-press timers

    /// End the delete repeat, whichever finger owned it.
    private func stopBackspaceRepeat() {
        backspaceTimer?.invalidate()
        backspaceTimer = nil
        backspaceTicks = 0
        backspaceTouch = nil
    }

    private func scheduleBackspaceRepeat(_ touch: UITouch) {
        backspaceTicks = 0
        backspaceTouch = touch
        backspaceTimer?.invalidate()
        backspaceTimer = Timer.scheduledTimer(
            withTimeInterval: Self.backspaceFirstDelay, repeats: false
        ) { [weak self] _ in
            guard let self, self.touchStates[touch] != nil else { return }
            self.backspaceTimer = Timer.scheduledTimer(
                withTimeInterval: Self.backspaceInterval, repeats: true
            ) { [weak self] _ in
                guard let self else { return }
                self.backspaceTicks += 1
                // Characters first; a sustained press accelerates to words.
                // The 12-tick mark matches Android's REPEAT_ACCEL_AFTER so a
                // hold of the same length removes a comparable amount of text
                // on both platforms.
                if self.backspaceTicks <= KeyboardViewController.backspaceAccelAfter {
                    // Route through handleBackspace, NOT a raw deleteBackward:
                    // the old path reset only Telex and Hangul and then deleted
                    // straight from the field, so holding backspace over a
                    // pinyin / romaji / kana run left those buffers intact and
                    // the next keystroke resurrected a word already erased.
                    self.handleBackspace()
                } else {
                    // Word-jump phase: finish every composer first so the words
                    // being removed are real field text, not composing state.
                    self.commitComposing()
                    if self.backspaceTicks % 2 == 0 {
                        self.noteInternalEdit()
                        self.deleteWordBackward()
                        self.updateSuggestionBar()
                    }
                }
            }
        }
    }

    private func scheduleSpaceCursorTimer(_ touch: UITouch) {
        let timer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in
            guard let self, let st = self.touchStates[touch], st.mode == .normal else { return }
            st.mode = .spaceCursor
            st.spacePanX = touch.location(in: self.keyArea).x
            self.commitComposing()
            self.updateSuggestionBar()
            self.hideKeyPreview()
            // The system keyboard blanks the key labels in trackpad mode;
            // dimming is the closest cheap cue.
            self.keyArea.alpha = 0.5
        }
        touchStates[touch]?.longPressTimer = timer
    }

    private func scheduleVariantTimer(_ touch: UITouch, _ key: KeyButton) {
        guard layer != .numpad, case .char(let ch) = key.keyType, Self.variantMap[ch] != nil else { return }
        let timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { [weak self] _ in
            guard let self, let st = self.touchStates[touch], st.mode == .normal else { return }
            st.mode = .variants
            self.hideKeyPreview()
            self.showVariantPopup(for: key)
        }
        touchStates[touch]?.longPressTimer = timer
    }

    // MARK: - Accent variant popup (long-press a key, slide, release)

    /// First entry is always the base character, like the system popup.
    /// Letter sets follow the US/Vietnamese system keyboard; ₫ added for VN.
    private static let variantMap: [String: [String]] = [
        "a": ["a", "à", "á", "â", "ä", "æ", "ã", "å", "ā"],
        "c": ["c", "ç", "ć", "č"],
        "d": ["d", "đ"],
        "e": ["e", "è", "é", "ê", "ë", "ē", "ė", "ę"],
        "i": ["i", "ì", "í", "î", "ï", "ī", "į"],
        "l": ["l", "ł"],
        "n": ["n", "ñ", "ń"],
        "o": ["o", "ò", "ó", "ô", "ö", "œ", "ø", "ō", "õ"],
        "s": ["s", "ß", "ś", "š"],
        "u": ["u", "ù", "ú", "û", "ü", "ū"],
        "y": ["y", "ÿ"],
        "z": ["z", "ž", "ź", "ż"],
        "0": ["0", "°"],
        "-": ["-", "–", "—", "•"],
        "/": ["/", "\\"],
        "$": ["$", "₫", "€", "£", "¥", "₩"],
        "&": ["&", "§"],
        "\"": ["\"", "«", "»", "„", "“", "”"],
        ".": [".", "…"],
        "?": ["?", "¿"],
        "!": ["!", "¡"],
        "'": ["'", "‘", "’", "`"],
        "%": ["%", "‰"],
        "=": ["=", "≠", "≈"],
        // Cyrillic (system Russian keyboard): е -> ё, ь -> ъ.
        "е": ["е", "ё"],
        "ь": ["ь", "ъ"],
        // Arabic alef hamza/madda forms, untypeable otherwise (أنا "I").
        "ا": ["ا", "أ", "إ", "آ", "ٱ"],
    ]

    private func showVariantPopup(for key: KeyButton) {
        guard case .char(let ch) = key.keyType, let baseVariants = Self.variantMap[ch] else { return }
        dismissVariantPopup()
        let upper = layer == .letters && shiftState != .off && currentLayout.shiftRows == nil
        variantOptions = upper ? baseVariants.map { $0.uppercased() } : baseVariants
        variantSelectedIndex = 0

        let f = view.convert(key.frame, from: keyArea)
        let ow = max(36, f.width)
        let h = f.height * 1.3
        let w = ow * CGFloat(variantOptions.count) + 8
        var x = f.minX - 4
        x = max(2, min(x, view.bounds.width - w - 2))
        let pop = UIView(frame: CGRect(x: x, y: max(2, f.minY - h - 4), width: w, height: h))
        pop.backgroundColor = keyFill
        pop.layer.cornerRadius = 9
        pop.layer.shadowColor = UIColor.black.cgColor
        pop.layer.shadowOpacity = 0.3
        pop.layer.shadowOffset = CGSize(width: 0, height: 1)
        pop.layer.shadowRadius = 5
        pop.isUserInteractionEnabled = false

        variantOptionLabels = []
        for (i, v) in variantOptions.enumerated() {
            let lb = UILabel(frame: CGRect(x: 4 + CGFloat(i) * ow, y: 4, width: ow, height: h - 8))
            lb.text = v
            lb.font = .systemFont(ofSize: 22)
            lb.textAlignment = .center
            lb.layer.cornerRadius = 6
            lb.layer.masksToBounds = true
            pop.addSubview(lb)
            variantOptionLabels.append(lb)
        }
        view.addSubview(pop)
        variantPopup = pop
        highlightVariant(0)
    }

    private func updateVariantSelection(x: CGFloat) {
        guard let pop = variantPopup, !variantOptionLabels.isEmpty else { return }
        let ow = (pop.bounds.width - 8) / CGFloat(variantOptionLabels.count)
        let idx = Int((x - pop.frame.minX - 4) / ow)
        highlightVariant(max(0, min(idx, variantOptionLabels.count - 1)))
    }

    private func highlightVariant(_ idx: Int) {
        variantSelectedIndex = idx
        for (i, lb) in variantOptionLabels.enumerated() {
            lb.backgroundColor = i == idx ? .systemBlue : .clear
            lb.textColor = i == idx ? .white : .label
        }
    }

    private func insertSelectedVariant() {
        guard variantSelectedIndex < variantOptions.count else { return }
        let v = variantOptions[variantSelectedIndex]
        commitComposing()
        noteInternalEdit()
        textDocumentProxy.insertText(v)
        if shiftState == .oneShot {
            shiftState = .off
            shiftDidChange()
        }
        updateSuggestionBar()
    }

    private func dismissVariantPopup() {
        variantPopup?.removeFromSuperview()
        variantPopup = nil
        variantOptionLabels = []
        variantOptions = []
    }

    // MARK: - Key actions

    private func handleCharacter(_ ch: String) {
        let isLetter = layer == .letters
        var out = ch
        if isLetter && shiftState != .off && currentLayout.shiftRows == nil {
            out = ch.uppercased()
        }

        if isLetter && vietActive, let c = out.first {
            // In VNI the digits row lives on the letters layer, so `isLetter`
            // (which means "the letters layer") already routes the modifiers
            // here. Digits reached through ?123 stay literal, matching Android.
            let prev = viet.composingText
            viet.input(c)
            applyComposingDiff(from: prev, to: viet.composingText)
        } else if isLetter && inputLang == "ko", let c = out.first {
            let prev = hangul.composingText
            hangul.input(c)
            applyComposingDiff(from: prev, to: hangul.composingText)
        } else if isLetter && inputLang == "ja", let c = out.first,
                  c.isASCII, c.isLetter, c.isLowercase {
            if jaConverting { finalizeJaConversion() }   // a new key finalizes
            let prev = romaji.composingText
            romaji.input(c)
            applyComposingDiff(from: prev, to: romaji.composingText)
        } else if isLetter && isZh, let c = out.first,
                  c.isASCII, c.isLetter, c.isLowercase {
            // Accumulate latin pinyin with live hanzi candidates on the bar.
            let prev = pinyin
            pinyin.append(c)
            applyComposingDiff(from: prev, to: pinyin)
        } else {
            commitComposing()
            noteInternalEdit()
            textDocumentProxy.insertText(out)
        }

        if shiftState == .oneShot {
            shiftState = .off
            shiftDidChange()
        }
        updateSuggestionBar()
    }

    /// Shift changes restyle Latin/Cyrillic keys in place; layouts with an
    /// explicit shift layer (Thai, Korean) swap the rows instead.
    private func shiftDidChange() {
        if layer == .letters && currentLayout.shiftRows != nil {
            rebuildKeys()
        } else {
            styleAllKeys()
        }
    }

    private func handleShift() {
        let now = Date()
        if now.timeIntervalSince(lastShiftTap) < 0.3 {
            shiftState = .locked
        } else {
            switch shiftState {
            case .off: shiftState = .oneShot
            case .oneShot, .locked: shiftState = .off
            }
        }
        lastShiftTap = now
        shiftDidChange()
    }

    private func handleBackspace() {
        if jaConverting {
            // Backspace during conversion: drop back to editing the kana.
            let shown = jaCandidates.indices.contains(jaCandIdx) ? jaCandidates[jaCandIdx] : ""
            cancelJaConversion()
            applyComposingDiff(from: shown, to: romaji.composingText)
        } else if romaji.hasComposingText {
            let prev = romaji.composingText
            romaji.backspace()
            applyComposingDiff(from: prev, to: romaji.composingText)
        } else if !pinyin.isEmpty {
            let prev = pinyin
            pinyin = String(pinyin.dropLast())
            applyComposingDiff(from: prev, to: pinyin)
        } else if viet.hasComposingText {
            let prev = viet.composingText
            viet.backspace()
            applyComposingDiff(from: prev, to: viet.composingText)
        } else if hangul.hasComposingText {
            let prev = hangul.composingText
            hangul.backspace()
            applyComposingDiff(from: prev, to: hangul.composingText)
        } else {
            noteInternalEdit()
            textDocumentProxy.deleteBackward()
        }
        maybeAutoShift()
        updateSuggestionBar()
    }

    /// Delete the word (plus its trailing whitespace) before the caret.
    private func deleteWordBackward() {
        guard let before = textDocumentProxy.documentContextBeforeInput, !before.isEmpty else { return }
        var count = 0
        var seenNonSpace = false
        for ch in before.reversed() {
            if ch == " " || ch == "\n" {
                if seenNonSpace { break }
            } else {
                seenNonSpace = true
            }
            count += 1
        }
        noteInternalEdit()
        for _ in 0..<count { textDocumentProxy.deleteBackward() }
    }

    private func handleSpace() {
        // Japanese: space converts kana->kanji (first press) then cycles
        // candidates; only a space with nothing composing types a space.
        if isJa {
            if jaConverting { cycleJaCandidate(); return }
            if startJaConversion() { return }
        }
        // Chinese: space commits the top hanzi candidate (no space typed).
        if isZh, !pinyin.isEmpty {
            // Only trust cached candidates that belong to THIS buffer. Lookup
            // is asynchronous, so a fast typist can hit space while the answer
            // for a shorter pinyin is still on screen; fall back to a direct
            // (synchronous) convert for that one commit, exactly like Android's
            // `zhTopCandidate`.
            let top: String
            if zhCandidatesQuery == pinyin, let first = zhCandidates.first {
                top = first
            } else {
                // Through `lookupQueue`, never straight on main: `convert`
                // lazily runs `ensureLoaded`, which writes both `dict` and the
                // `syllables` Set. A background lookup can be running right
                // now, and `pendingLookup.cancel()` does not stop one already
                // in flight, so an unsynchronised main-thread call here is a
                // real data race (and could open the database twice).
                let conv = pinyinConv
                let query = pinyin
                top = lookupQueue.sync { conv.convert(query).first } ?? query
            }
            commitZh(top)
            return
        }
        let now = Date()
        // Double-space period, the iOS habit: "word  " -> "word. "
        // (ideographic 。 on the CJK layouts, like the system keyboards).
        if now.timeIntervalSince(lastSpaceTap) < 0.4,
           !viet.hasComposingText, !hangul.hasComposingText,
           let before = textDocumentProxy.documentContextBeforeInput,
           before.hasSuffix(" "),
           before.count >= 2 {
            let prior = before[before.index(before.endIndex, offsetBy: -2)]
            if prior.isLetter || prior.isNumber {
                noteInternalEdit()
                textDocumentProxy.deleteBackward()
                let cjk = isZh || isJa
                textDocumentProxy.insertText(cjk ? "。" : ". ")
                lastSpaceTap = .distantPast
                maybeAutoShift()
                updateSuggestionBar()
                return
            }
        }
        lastSpaceTap = now

        commitWordWithAutocorrect()
        noteInternalEdit()
        textDocumentProxy.insertText(" ")
        maybeAutoShift()
        updateSuggestionBar()
    }

    private func handleReturn() {
        // CJK: the first return only finalizes the run in the field (kanji
        // candidate / kana / raw pinyin); a bare return inserts the newline.
        if jaConverting || romaji.hasComposingText || !pinyin.isEmpty {
            commitComposing()
            updateSuggestionBar()
            return
        }
        commitComposing()
        noteInternalEdit()
        textDocumentProxy.insertText("\n")
        maybeAutoShift()
        updateSuggestionBar()
    }

    // MARK: - Composing helpers

    /// Replace the tail of the on-screen word so it goes from `prev` to `new`
    /// with the fewest proxy operations (delete differing suffix, insert).
    private func applyComposingDiff(from prev: String, to new: String) {
        let p = Array(prev)
        let n = Array(new)
        var common = 0
        while common < p.count && common < n.count && p[common] == n[common] { common += 1 }
        noteInternalEdit()
        for _ in 0..<(p.count - common) {
            textDocumentProxy.deleteBackward()
        }
        if common < n.count {
            textDocumentProxy.insertText(String(n[common...]))
        }
    }

    /// End the current composing word, leaving its text as-is in the field.
    private func commitComposing() {
        _ = telex.commitWord()
        _ = vni.commitWord()
        _ = hangul.commit()
        // Nothing is composing after this, so no cached candidate set belongs
        // to the bar any more (see [endJaConversion]).
        jaCandidatesQuery = ""
        if jaConverting {
            finalizeJaConversion()   // the displayed candidate stays
        } else if romaji.hasComposingText {
            // commit() may finalize a trailing "n" as ん - mirror that edit.
            let prev = romaji.composingText
            let final = romaji.commit()
            if final != prev { applyComposingDiff(from: prev, to: final) }
        }
        if !pinyin.isEmpty {
            pinyin = ""              // the raw pinyin stays in the field
            zhCandidates = []; zhCandidatesQuery = ""; jaCandidatesQuery = ""
        }
    }

    // MARK: - Japanese henkan / Chinese pinyin commits

    /// Space on a kana run: start conversion, field shows the top candidate.
    private func startJaConversion() -> Bool {
        guard romaji.hasComposingText else { return false }
        let shown = romaji.composingText
        let reading = romaji.commit()
        guard !reading.isEmpty else { return false }
        jaReading = reading
        // Serialised with the background candidate lookups for the same reason
        // as the pinyin commit above: `convert` lazily initialises the shared
        // dictionary, so a concurrent main-thread call is a data race.
        var cands = lookupQueue.sync { Array(kanjiConv.convert(reading).prefix(12)) }
        if cands.isEmpty { cands = [reading] }
        jaCandidates = cands
        jaCandIdx = 0
        jaConverting = true
        applyComposingDiff(from: shown, to: cands[0])
        updateSuggestionBar()
        return true
    }

    /// Space again: highlight (and show in the field) the next candidate.
    private func cycleJaCandidate() {
        guard jaConverting, !jaCandidates.isEmpty else { return }
        let prev = jaCandidates[jaCandIdx]
        jaCandIdx = (jaCandIdx + 1) % jaCandidates.count
        applyComposingDiff(from: prev, to: jaCandidates[jaCandIdx])
        updateSuggestionBar()
    }

    /// Finalize the highlighted candidate (return / a new key).
    private func finalizeJaConversion() {
        guard jaConverting else { return }
        endJaConversion()
    }

    /// Backspace during conversion: back to editing the kana reading.
    private func cancelJaConversion() {
        let reading = jaReading
        endJaConversion()
        romaji.load(reading)
    }

    private func endJaConversion() {
        jaConverting = false
        jaCandidates = []
        jaCandIdx = 0
        jaReading = ""
        // The bar no longer belongs to any reading. Without this the guard in
        // `updateSuggestionBar` still thinks the visible bar matches the next
        // identical reading and skips the placeholder, so typing the same kana
        // a second time left the idle action chips up until the lookup landed.
        jaCandidatesQuery = ""
    }

    // MARK: - Japanese flick (12-key) input

    private func showFlickKeyboard() {
        let fv: FlickInputView
        if let existing = flickView {
            fv = existing
        } else {
            fv = FlickInputView()
            fv.translatesAutoresizingMaskIntoConstraints = false
            fv.onKana = { [weak self] in self?.flickInputKana($0) }
            fv.onSymbol = { [weak self] in self?.flickInputSymbol($0) }
            fv.onBackspace = { [weak self] in self?.handleBackspace() }
            fv.onBackspaceWord = { [weak self] in
                guard let self else { return }
                // Finish every composer first, so the words being removed are
                // real field text rather than composing state.
                self.commitComposing()
                self.noteInternalEdit()
                self.deleteWordBackward()
                self.updateSuggestionBar()
            }
            fv.onSpace = { [weak self] in self?.handleSpace() }
            fv.onReturn = { [weak self] in self?.handleReturn() }
            fv.onDakuten = { [weak self] in self?.flickDakuten() }
            fv.onSwitchToRomaji = { [weak self] in self?.flickSwitchToRomaji() }
            fv.onEmoji = { [weak self] in self?.toggleEmojiPanel(backTitle: "あ") }
            fv.onTapSound = { [weak self] in self?.playClick() }
            keyArea.addSubview(fv)
            NSLayoutConstraint.activate([
                fv.topAnchor.constraint(equalTo: keyArea.topAnchor),
                fv.leadingAnchor.constraint(equalTo: keyArea.leadingAnchor),
                fv.trailingAnchor.constraint(equalTo: keyArea.trailingAnchor),
                fv.bottomAnchor.constraint(equalTo: keyArea.bottomAnchor),
            ])
            // Same system globe behaviour as the QWERTY keyboard's globe key:
            // tap = next keyboard, long-press = the keyboard picker.
            fv.globeButton.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
            flickView = fv
        }
        fv.showsGlobe = needsInputModeSwitchKey
        fv.isHidden = false
        keyArea.bringSubviewToFront(fv)
    }

    private func hideFlickKeyboard() {
        flickView?.isHidden = true
        dismissEmojiPanel()
    }

    /// Toggle the emoji picker over the keys (the QWERTY emoji key, the flick
    /// ☺ key). [backTitle] labels the picker's key back to the letters.
    private func toggleEmojiPanel(backTitle: String) {
        if emojiPanel != nil { dismissEmojiPanel(); return }
        commitComposing()
        let panel = EmojiPanelView()
        panel.backTitle = backTitle
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.onTapSound = { [weak self] in self?.playClick() }
        panel.onPick = { [weak self] in self?.insertEmoji($0) }
        panel.onBackspace = { [weak self] in self?.handleBackspace() }
        panel.onBack = { [weak self] in self?.dismissEmojiPanel() }
        view.addSubview(panel)
        NSLayoutConstraint.activate([
            panel.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            panel.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            panel.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            panel.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        emojiPanel = panel
    }

    private func dismissEmojiPanel() {
        emojiPanel?.removeFromSuperview()
        emojiPanel = nil
    }

    /// Insert an emoji: finalize any composing run, type it, remember it as recent.
    private func insertEmoji(_ e: String) {
        commitComposing()
        noteInternalEdit()
        textDocumentProxy.insertText(e)
        AppGroupStore.shared.pushEmojiRecent(e)
        updateSuggestionBar()
    }

    /// A flick produced a kana: append it to the SAME composing buffer the
    /// romaji path uses, so all henkan / candidate logic is shared.
    private func flickInputKana(_ kana: String) {
        if jaConverting { finalizeJaConversion() }
        let prev = romaji.composingText
        romaji.load(prev + kana)
        applyComposingDiff(from: prev, to: romaji.composingText)
        updateSuggestionBar()
    }

    /// A flick produced a punctuation mark (、。？！…): finalize any kana run,
    /// then insert the mark literally (it must not enter the kana buffer or
    /// space would try to convert it).
    private func flickInputSymbol(_ mark: String) {
        commitComposing()
        noteInternalEdit()
        textDocumentProxy.insertText(mark)
        updateSuggestionBar()
    }

    /// The 小゛゜ key: cycle the LAST kana in the buffer through its
    /// dakuten / handakuten / small forms (Android KEYCODE_KANA_MOD parity).
    private func flickDakuten() {
        guard !jaConverting, romaji.hasComposingText else { return }
        let cur = romaji.composingText
        guard let last = cur.last else { return }
        // The cycle map is keyed by hiragana; map katakana down and back so the
        // key works the same in katakana mode.
        let scalar = last.unicodeScalars.first!.value
        let isKata = scalar >= 0x30A1 && scalar <= 0x30F6
        let hira: Character = isKata
            ? Character(UnicodeScalar(scalar - 0x60)!) : last
        guard let nextHira = Self.dakutenCycle[hira] else { return }
        let next: Character = isKata
            ? Character(UnicodeScalar(nextHira.unicodeScalars.first!.value + 0x60)!)
            : nextHira
        let prev = cur
        romaji.load(String(cur.dropLast()) + String(next))
        applyComposingDiff(from: prev, to: romaji.composingText)
        updateSuggestionBar()
    }

    /// The ABC key: switch to the romaji (QWERTY) Japanese mode, where latin
    /// letters, numbers and symbols are reachable.
    private func flickSwitchToRomaji() {
        commitComposing()
        inputLang = "ja"
        AppGroupStore.shared.keyboardInputLang = "ja"
        prewarmCJK()
        shiftState = .off
        layer = .letters
        rebuildKeys()
        updateSuggestionBar()
    }

    /// Closed cycle for the 小゛゜ modifier: base -> dakuten -> handakuten ->
    /// small -> base. Only kana that have a variant appear; others are no-ops.
    private static let dakutenCycle: [Character: Character] = [
        "か": "が", "が": "か", "き": "ぎ", "ぎ": "き", "く": "ぐ", "ぐ": "く",
        "け": "げ", "げ": "け", "こ": "ご", "ご": "こ",
        "さ": "ざ", "ざ": "さ", "し": "じ", "じ": "し", "す": "ず", "ず": "す",
        "せ": "ぜ", "ぜ": "せ", "そ": "ぞ", "ぞ": "そ",
        "た": "だ", "だ": "た", "ち": "ぢ", "ぢ": "ち", "て": "で", "で": "て",
        "と": "ど", "ど": "と", "つ": "づ", "づ": "っ", "っ": "つ",
        "は": "ば", "ば": "ぱ", "ぱ": "は", "ひ": "び", "び": "ぴ", "ぴ": "ひ",
        "ふ": "ぶ", "ぶ": "ぷ", "ぷ": "ふ", "へ": "べ", "べ": "ぺ", "ぺ": "へ",
        "ほ": "ぼ", "ぼ": "ぽ", "ぽ": "ほ",
        "う": "ゔ", "ゔ": "う",
        "あ": "ぁ", "ぁ": "あ", "い": "ぃ", "ぃ": "い", "え": "ぇ", "ぇ": "え",
        "お": "ぉ", "ぉ": "お",
        "や": "ゃ", "ゃ": "や", "ゆ": "ゅ", "ゅ": "ゆ", "よ": "ょ", "ょ": "よ",
        "わ": "ゎ", "ゎ": "わ",
    ]

    /// Commit [text] (a chosen hanzi candidate, or the raw pinyin) and reset.
    private func commitZh(_ text: String) {
        applyComposingDiff(from: pinyin, to: text)
        pinyin = ""
        zhCandidates = []; zhCandidatesQuery = ""; jaCandidatesQuery = ""
        updateSuggestionBar()
    }

    /// Commit on a word boundary; when autocorrect is ON, replace a typo with
    /// the dictionary fix (never for literal-intent or known English words).
    /// Vietnamese only - Hangul commits as typed.
    private func commitWordWithAutocorrect() {
        if hangul.hasComposingText {
            commitComposing()
            return
        }
        let word = viet.composingText
        let literal = viet.literalIntent
        commitComposing()
        guard autocorrectEnabled, !literal, word.count >= 2 else { return }
        guard let corrector, !corrector.isValid(word), !corrector.isEnglish(word) else { return }
        if let fixed = corrector.fix(word) {
            noteInternalEdit()
            for _ in 0..<word.count {
                textDocumentProxy.deleteBackward()
            }
            textDocumentProxy.insertText(fixed)
        }
    }

    /// Replace the current composing word with `replacement` (suggestion tap).
    private func replaceComposing(with replacement: String) {
        let word = viet.composingText
        commitComposing()
        noteInternalEdit()
        for _ in 0..<word.count {
            textDocumentProxy.deleteBackward()
        }
        textDocumentProxy.insertText(replacement)
        updateSuggestionBar()
    }

    /// One-shot shift at a sentence start, like the system keyboard. Gated on
    /// the field asking for sentence capitalization, and only for layouts
    /// where shift means case (Latin, Cyrillic) - never Thai/Korean/Arabic.
    private func maybeAutoShift() {
        guard layer == .letters, shiftState == .off else { return }
        guard currentLayout.hasShift, currentLayout.shiftRows == nil else { return }
        // ja/zh ride the QWERTY layout but type CJK - no sentence caps.
        guard !isJa, !isZh else { return }
        guard textDocumentProxy.autocapitalizationType == .sentences else { return }
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let shouldCap: Bool
        if before.isEmpty || before.hasSuffix("\n") {
            shouldCap = true
        } else if before.hasSuffix(". ") || before.hasSuffix("! ") || before.hasSuffix("? ") {
            shouldCap = true
        } else {
            shouldCap = false
        }
        if shouldCap {
            shiftState = .oneShot
            styleAllKeys()
        }
    }

    /// Key-tap haptic. Android has had one since the beginning; iOS only ever
    /// played the click sound, which is why the same keyboard felt flatter
    /// here. A keyboard extension can only vibrate with Full Access granted,
    /// so this is best-effort and silently absent otherwise.
    /// Gated at the CALL site, not captured once at creation: as a lazy that
    /// resolved `hasFullAccess` on first use, granting Full Access mid-session
    /// left haptics dead until the keyboard was rebuilt. Re-preparing after
    /// each tap also keeps the Taptic engine warm, so the first key after a
    /// pause is not silently dropped.
    private let tapHaptic = UIImpactFeedbackGenerator(style: .light)

    private func playClick() {
        UIDevice.current.playInputClick()
        guard hasFullAccess else { return }
        tapHaptic.impactOccurred(intensity: 0.5)
        tapHaptic.prepare()
    }

    // MARK: - Result panel (translate / reply / refine results)

    private func setupResultPanel() {
        resultPanel = UIView()
        resultPanel.backgroundColor = .systemBackground
        resultPanel.isHidden = true
        resultPanel.translatesAutoresizingMaskIntoConstraints = false
        resultPanel.heightAnchor.constraint(equalToConstant: resultPanelHeight).isActive = true

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        resultPanel.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: resultPanel.topAnchor, constant: 8),
            stack.leadingAnchor.constraint(equalTo: resultPanel.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: resultPanel.trailingAnchor, constant: -12),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: resultPanel.bottomAnchor, constant: -8),
        ])

        resultErrorLabel = UILabel()
        resultErrorLabel.font = .systemFont(ofSize: 13)
        resultErrorLabel.textColor = .systemRed
        resultErrorLabel.numberOfLines = 2
        resultErrorLabel.isHidden = true
        stack.addArrangedSubview(resultErrorLabel)

        upgradeBtn = UIButton(type: .system)
        upgradeBtn.setTitle(KB.t("upgradeUnlimited"), for: .normal)
        upgradeBtn.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        upgradeBtn.setTitleColor(.white, for: .normal)
        upgradeBtn.backgroundColor = primaryColor
        upgradeBtn.layer.cornerRadius = 8
        upgradeBtn.contentEdgeInsets = UIEdgeInsets(top: 8, left: 14, bottom: 8, right: 14)
        upgradeBtn.addTarget(self, action: #selector(upgradeTapped), for: .touchUpInside)
        upgradeBtn.isHidden = true
        stack.addArrangedSubview(upgradeBtn)

        let actionStack = UIStackView()
        actionStack.axis = .horizontal
        actionStack.spacing = 12

        let closeBtn = smallButton(title: "✕", action: #selector(closeResultTapped))
        actionStack.addArrangedSubview(closeBtn)
        actionStack.addArrangedSubview(UIView())
        stack.addArrangedSubview(actionStack)

        mainStack.addArrangedSubview(resultPanel)
    }

    private func smallButton(title: String, action: Selector) -> UIButton {
        let btn = UIButton(type: .system)
        btn.setTitle(title, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 13, weight: .semibold)
        btn.setTitleColor(primaryColor, for: .normal)
        btn.backgroundColor = primaryColor.withAlphaComponent(0.1)
        btn.layer.cornerRadius = 6
        btn.contentEdgeInsets = UIEdgeInsets(top: 4, left: 10, bottom: 4, right: 10)
        btn.addTarget(self, action: action, for: .touchUpInside)
        return btn
    }

    // MARK: - TransKey actions

    /// Translate the whole field and replace it in place, arming the red undo
    /// chip - exactly the Android chip behavior (no result popup, the inserted
    /// text IS the result).
    @objc private func translateTapped() {
        guard !actionInFlight else { return }
        commitComposing()
        actionInFlight = true
        showBarProcessing()
        // Overlap the TLS handshake with the ~0.6s field walk below.
        if hasFullAccess { api.warmUpConnection() }

        actionTask = Task { @MainActor in
            // A cancelled task no longer owns the bar or the flag: the abort
            // already restored both and a newer action may be running.
            defer { if !Task.isCancelled { actionTask = nil } }
            guard let field = await captureFieldForAction() else { return }
            let token = actionSeq
            do {
                let store = AppGroupStore.shared
                // The user's OWN draft: no scam check (bigger, slower prompt
                // for a warning this path never shows).
                let json = try await api.translate(
                    text: field.trimmed,
                    targetLang: store.targetLang,
                    sourceLang: store.sourceLang,
                    scamCheck: false
                )
                guard !Task.isCancelled else { return }
                actionInFlight = false
                applyActionResult(field: field, replacement: extractTranslation(json), token: token)
            } catch {
                guard !Task.isCancelled else { return }
                actionInFlight = false
                showActionBar()
                handleRequestError(error)
            }
        }
    }

    /// Translate the CLIPBOARD and show it in a reading panel over the keys
    /// (X returns to typing). Covers the "understand the incoming message"
    /// case the in-field actions can't reach: copy their message, tap, read.
    /// UIPasteboard returns nil without Full Access - same requirement every
    /// network chip already has.
    @objc private func clipboardTranslateTapped() {
        guard !actionInFlight else { return }
        commitComposing()
        let raw = UIPasteboard.general.string?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !raw.isEmpty else {
            showResultError(KB.t("clipboardEmpty"))
            return
        }
        let text = String(raw.prefix(3000))

        // No token needed here: the clipboard flow shows a read-only panel and
        // never writes to the field, so a late result cannot corrupt anything.
        actionInFlight = true
        showBarProcessing()

        Task { @MainActor in
            do {
                let store = AppGroupStore.shared
                let json = try await api.translate(
                    text: text,
                    targetLang: store.targetLang,
                    sourceLang: store.sourceLang
                )
                actionInFlight = false
                showActionBar()
                // Scam warning (server drops "none", so present = warn). A
                // received message the user copied is exactly the fraud target.
                var scamTitle: String?
                var scamDetail: String?
                var scamHigh = false
                if let scam = json["scamRisk"] as? [String: Any],
                   let level = scam["level"] as? String, level == "low" || level == "high" {
                    scamHigh = level == "high"
                    scamTitle = KB.t(scamHigh ? "scamHigh" : "scamLow")
                    let reason = (scam["reason"] as? String)?
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    scamDetail = (reason?.isEmpty == false) ? reason : KB.t("scamHint")
                }
                showClipboardPanel(
                    translated: extractTranslation(json),
                    scamTitle: scamTitle,
                    scamDetail: scamDetail,
                    scamHigh: scamHigh
                )
            } catch {
                actionInFlight = false
                showActionBar()
                handleRequestError(error)
            }
        }
    }

    @objc private func replyTapped() {
        guard !actionInFlight else { return }
        commitComposing()
        actionInFlight = true
        showBarProcessing()
        // Overlap the TLS handshake with the ~0.6s field walk below.
        if hasFullAccess { api.warmUpConnection() }

        actionTask = Task { @MainActor in
            // A cancelled task no longer owns the bar or the flag: the abort
            // already restored both and a newer action may be running.
            defer { if !Task.isCancelled { actionTask = nil } }
            guard let field = await captureFieldForAction() else { return }
            let token = actionSeq
            do {
                // Reply composes in the OTHER party's language: the keyboard-
                // local reply pair (picker's Trả lời scope), NOT the shared
                // read/translate pair the Dịch chips use - with Auto->VI set
                // for reading, the old code answered people in Vietnamese.
                // APIClient treats "auto" the same as nil (omits sourceLang).
                let store = AppGroupStore.shared
                let json = try await api.translate(
                    text: field.trimmed,
                    targetLang: store.replyTargetLang,
                    sourceLang: store.replySourceLang,
                    isReply: true,
                    scamCheck: false
                )
                guard !Task.isCancelled else { return }
                actionInFlight = false
                applyActionResult(field: field, replacement: extractTranslation(json), token: token)
            } catch {
                guard !Task.isCancelled else { return }
                actionInFlight = false
                showActionBar()
                handleRequestError(error)
            }
        }
    }

    // MARK: - Field capture (translate / reply / refine input)

    /// The text an in-field action sends and later replaces. `before`/`after`
    /// are the proxy windows at the caret, kept for the apply-time guard;
    /// `text` is the whole field when the walk succeeded (else just the two
    /// windows) and `tailUTF16` is the caret-to-end distance of that text.
    private struct FieldCapture {
        let before: String
        let after: String
        let text: String
        let tailUTF16: Int
        var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    }

    private static let walkMaxSteps = 400
    private static let walkMaxUTF16 = 20_000
    private static let walkSettleTimeout: TimeInterval = 0.2
    private static let walkQuietPeriod: TimeInterval = 0.06

    /// Shared capture step for the in-field actions, run after the bar went
    /// into its processing state. nil = nothing to send; the bar is already
    /// restored and any error shown.
    /// Cancel the running field action and hand the chips back immediately.
    /// Its result would be dropped by the `actionSeq` guard anyway.
    private func abortFieldAction() {
        guard let task = actionTask else { return }
        actionTask = nil
        task.cancel()
        actionInFlight = false
        showActionBar()
    }

    private func captureFieldForAction() async -> FieldCapture? {
        let token = actionSeq
        let field = await captureField()
        guard !Task.isCancelled else { return nil }
        guard token == actionSeq else {
            actionInFlight = false
            showActionBar()
            return nil
        }
        guard !field.trimmed.isEmpty else {
            actionInFlight = false
            showActionBar()
            showResultError(KB.t("noFieldText"))
            return nil
        }
        return field
    }

    /// Read the WHOLE field. The proxy only exposes a window around the caret
    /// (on-device: bounded by the current line or even sentence), so a
    /// multi-line message used to be sent one line at a time. Walk the caret
    /// window by window to the end, back to the start, then return it to
    /// where the user left it. Read-only and bounded: every move waits for
    /// the proxy to report the new context (it updates asynchronously), any
    /// timeout or cap falls back to the plain caret window, and the keys are
    /// disabled so a tap cannot type into the field mid-walk.
    private func captureField() async -> FieldCapture {
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let after = textDocumentProxy.documentContextAfterInput ?? ""
        let window = FieldCapture(before: before, after: after, text: before + after, tailUTF16: after.utf16.count)

        cancelAllGestures()
        keyArea.isUserInteractionEnabled = false
        ownProxyChanges += 1
        defer {
            ownProxyChanges -= 1
            keyArea.isUserInteractionEnabled = true
            lastInternalEdit = Date()
        }
        guard let walked = await walkField(before: before, after: after) else { return window }
        return FieldCapture(before: before, after: after, text: walked.head + walked.tail, tailUTF16: walked.tail.utf16.count)
    }

    private func walkField(before: String, after: String) async -> (head: String, tail: String)? {
        let origin = (b: before, a: after)
        var offset = 0   // confirmed UTF-16 distance from the original caret
        var steps = 0
        var cur = origin

        // Forward: the caret-to-end half.
        var tail = ""
        while true {
            steps += 1
            guard steps <= Self.walkMaxSteps, tail.utf16.count <= Self.walkMaxUTF16 else {
                return await abortWalk(offset: offset, origin: origin)
            }
            if !cur.a.isEmpty {
                let n = cur.a.utf16.count
                let prev = cur
                walkMove(n)
                guard let next = await readContext(until: { $0 != prev.b || $1 != prev.a }) else {
                    return await abortWalk(offset: offset + n, origin: origin)
                }
                tail += prev.a
                offset += n
                cur = next
            } else {
                // The window stops here: the field end, or a line/sentence
                // boundary the proxy will not look past. Step one unit and
                // check the new window against the text read so far.
                let prev = cur
                walkMove(1)
                guard let next = await readContext(until: { $0 != prev.b || $1 != prev.a }) else { break }
                let known = origin.b + tail
                let stepped = next.b.dropLast()
                // The bounce test goes first: a one-unit window leaves `stepped`
                // empty, an empty string passes the real-step test, and reading
                // a bounce as a step loops until the step cap aborts the walk.
                if !next.a.isEmpty, tail.hasSuffix(next.a),
                   known.dropLast(next.a.count).hasSuffix(next.b) {
                    // Past the end Messages does not ignore the move: it bounces
                    // the caret back to the start of the last line. That IS the
                    // end, and the caret now sits next.a before it.
                    offset -= next.a.utf16.count
                    break
                } else if !next.b.isEmpty, known.hasSuffix(stepped) || stepped.hasSuffix(known) {
                    // A real step: the stepped-over unit closes the new window.
                    tail += String(next.b.last!)
                    offset += 1
                    cur = next
                } else if next.b.isEmpty {
                    // A window that excludes the unit: it was the line break.
                    tail += "\n"
                    offset += 1
                    cur = next
                } else {
                    return await abortWalk(offset: offset + 1, origin: origin)
                }
            }
        }

        // Back to the original caret, then backward: the start-to-caret half.
        walkMove(-offset)
        guard await readContext(until: { $0 == origin.b && $1 == origin.a }) != nil else { return nil }
        offset = 0
        cur = origin
        var head = ""
        while true {
            steps += 1
            guard steps <= Self.walkMaxSteps, head.utf16.count + tail.utf16.count <= Self.walkMaxUTF16 else {
                return await abortWalk(offset: offset, origin: origin)
            }
            if !cur.b.isEmpty {
                let n = cur.b.utf16.count
                let prev = cur
                walkMove(-n)
                guard let next = await readContext(until: { $0 != prev.b || $1 != prev.a }) else {
                    return await abortWalk(offset: offset - n, origin: origin)
                }
                head = prev.b + head
                offset -= n
                cur = next
            } else {
                // Mirror of the forward probe, including the bounce at the start.
                let prev = cur
                walkMove(-1)
                guard let next = await readContext(until: { $0 != prev.b || $1 != prev.a }) else { break }
                let known = head + tail
                let stepped = next.a.dropFirst()
                if !next.b.isEmpty, head.hasPrefix(next.b),
                   known.dropFirst(next.b.count).hasPrefix(next.a) {
                    // X bounces a move past the start to the END of the first
                    // sentence: the window then shows text already read.
                    offset += next.b.utf16.count
                    break
                } else if !next.a.isEmpty, known.hasPrefix(stepped) || stepped.hasPrefix(known) {
                    head = String(next.a.first!) + head
                    offset -= 1
                    cur = next
                } else if next.a.isEmpty {
                    head = "\n" + head
                    offset -= 1
                    cur = next
                } else {
                    return await abortWalk(offset: offset - 1, origin: origin)
                }
            }
        }

        walkMove(-offset)
        guard await readContext(until: { $0 == origin.b && $1 == origin.a }) != nil else { return nil }
        return (head, tail)
    }

    /// Return the caret to the original spot after a failed walk. Best effort:
    /// the caller falls back to the caret window, and the apply-time guard
    /// drops the result if the caret did not land back where it was.
    private func abortWalk(offset: Int, origin: (b: String, a: String)) async -> (head: String, tail: String)? {
        if offset != 0 {
            walkMove(-offset)
            _ = await readContext(until: { $0 == origin.b && $1 == origin.a })
        }
        return nil
    }

    private func walkMove(_ offset: Int) {
        lastInternalEdit = Date()
        textDocumentProxy.adjustTextPosition(byCharacterOffset: offset)
    }

    /// Poll the proxy context until it SETTLES on a value where `done` holds,
    /// or the timeout runs out with the settled value still failing (nil).
    /// Sleeping yields the main run loop, which is what lets the host's
    /// asynchronous context update arrive at all.
    ///
    /// The first change is not the answer: the proxy shifts its cached window
    /// locally the moment the caret moves, and web views (WKWebView) then
    /// report the PREVIOUS context (~20 ms) before the real one (~35 ms). The
    /// local guess shows an empty side whenever the move crosses the cached
    /// window, which the walk read as a field edge; it then replaced text in
    /// the wrong place. Only a value that held still for `walkQuietPeriod`
    /// counts.
    private func readContext(
        timeout: TimeInterval? = nil,
        until done: (String, String) -> Bool
    ) async -> (b: String, a: String)? {
        let deadline = Date().addingTimeInterval(timeout ?? Self.walkSettleTimeout)
        let hardStop = deadline.addingTimeInterval(Self.walkSettleTimeout)
        var last = (b: textDocumentProxy.documentContextBeforeInput ?? "",
                    a: textDocumentProxy.documentContextAfterInput ?? "")
        var lastChange = Date()
        while true {
            try? await Task.sleep(nanoseconds: 10_000_000)
            let now = Date()
            let cur = (b: textDocumentProxy.documentContextBeforeInput ?? "",
                       a: textDocumentProxy.documentContextAfterInput ?? "")
            if cur != last {
                last = cur
                lastChange = now
            }
            let settled = now.timeIntervalSince(lastChange) >= Self.walkQuietPeriod
            if settled, done(last.b, last.a) { return last }
            // A host that never stops flickering gives no usable answer.
            if (settled && now >= deadline) || now >= hardStop { return nil }
        }
    }

    /// Success path shared by translate/reply/refine: swap the CAPTURED
    /// text for the result and arm the undo chip. The chip stays until the
    /// user edits the field or switches fields (Android parity, no timer).
    ///
    /// Deletes exactly the captured text and nothing more: whatever the walk
    /// could not read stays intact. adjustTextPosition counts UTF-16 code
    /// units while deleteBackward removes grapheme clusters - hence the
    /// different units for the forward move vs the delete count (emoji-safe).
    private func applyActionResult(field: FieldCapture, replacement: String, token: Int) {
        guard !replacement.isEmpty else {
            showActionBar()
            showResultError(KB.t("emptyResult"))
            return
        }
        // Two things must still hold. First the SESSION: `actionSeq` is bumped
        // by any external text change, field switch or dismissal, so a result
        // can never land in a different field that happens to contain the same
        // text. Second the CONTENT: the delete count below is derived from the
        // captured window, so if the user kept typing meanwhile, applying now
        // would delete the wrong number of characters and destroy what they
        // wrote after tapping.
        guard token == actionSeq,
              (textDocumentProxy.documentContextBeforeInput ?? "") == field.before,
              (textDocumentProxy.documentContextAfterInput ?? "") == field.after
        else {
            showActionBar()
            // Only explain a drop the user can still act on: after a session
            // change (other field, keyboard gone) the message would be noise.
            if token == actionSeq { showResultError(KB.t("textChanged")) }
            return
        }
        actionReplaceInProgress = true
        noteInternalEdit()
        if field.tailUTF16 > 0 {
            textDocumentProxy.adjustTextPosition(byCharacterOffset: field.tailUTF16)
        }
        for _ in 0..<field.text.count {
            textDocumentProxy.deleteBackward()
        }
        textDocumentProxy.insertText(replacement)
        // Re-stamp AFTER the edits: the deletes above arrive as late async
        // textDidChange callbacks, which must not read as "external" and wipe
        // the undo snapshot we are about to arm.
        lastInternalEdit = Date()
        actionReplaceInProgress = false
        settleOwnBurst(endingWith: replacement)
        undoSnapshot = field.text
        undoReplacement = replacement
        showActionBar()
    }

    /// A whole-field replace is hundreds of deletes, and the host reports them
    /// one textDidChange at a time, well past the 0.15 s internal-edit window -
    /// which wiped the undo chip right after it was armed. Keep treating the
    /// burst as ours until the proxy shows its final insert and then holds
    /// still for a moment (the old and new text can share an ending, e.g. a
    /// trailing link, so the ending alone proves nothing). 3 s cap.
    private func settleOwnBurst(endingWith inserted: String) {
        let marker = String(inserted.trimmingCharacters(in: .whitespacesAndNewlines).suffix(8))
        ownProxyChanges += 1
        Task { @MainActor in
            let deadline = Date().addingTimeInterval(3.0)
            var last = ""
            var stableSince = Date()
            while Date() < deadline {
                let b = textDocumentProxy.documentContextBeforeInput ?? ""
                if b != last {
                    last = b
                    stableSince = Date()
                } else if Date().timeIntervalSince(stableSince) >= 0.3,
                          b.trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix(marker) {
                    break
                }
                try? await Task.sleep(nanoseconds: 20_000_000)
            }
            lastInternalEdit = Date()
            ownProxyChanges -= 1
        }
    }

    /// Restore the field to its pre-action text, then drop the chip. The
    /// caret still sits at the end of the inserted replacement (any caret
    /// move or edit since would have cleared the snapshot via textDidChange /
    /// noteInternalEdit), so deleting replacement.count graphemes removes
    /// exactly what the action inserted.
    @objc private func undoTapped() {
        guard let snapshot = undoSnapshot, let inserted = undoReplacement else { return }
        undoSnapshot = nil
        undoReplacement = nil
        actionReplaceInProgress = true
        noteInternalEdit()
        for _ in 0..<inserted.count {
            textDocumentProxy.deleteBackward()
        }
        textDocumentProxy.insertText(snapshot)
        lastInternalEdit = Date()
        actionReplaceInProgress = false
        settleOwnBurst(endingWith: snapshot)
        showActionBar()
    }

    @objc private func refineTapped() {
        guard AppGroupStore.shared.featureRefine else { return }
        guard !actionInFlight else { return }
        commitComposing()
        actionInFlight = true
        showBarProcessing()
        // Overlap the TLS handshake with the ~0.6s field walk below.
        if hasFullAccess { api.warmUpConnection() }

        actionTask = Task { @MainActor in
            // A cancelled task no longer owns the bar or the flag: the abort
            // already restored both and a newer action may be running.
            defer { if !Task.isCancelled { actionTask = nil } }
            guard let field = await captureFieldForAction() else { return }
            let token = actionSeq
            do {
                let json = try await api.refine(text: field.trimmed)
                guard !Task.isCancelled else { return }
                actionInFlight = false
                applyActionResult(field: field, replacement: extractTranslation(json), token: token)
            } catch {
                guard !Task.isCancelled else { return }
                actionInFlight = false
                showActionBar()
                handleRequestError(error)
            }
        }
    }

    // MARK: - Error panel (the panel only ever shows errors now; successful
    // actions replace the field directly and arm the undo chip instead)

    @objc private func closeResultTapped() {
        resultPanel.isHidden = true
        resultPanelVisible = false
        upgradeBtn?.isHidden = true
        updateHeight()
    }

    private func showResultError(_ message: String) {
        if !resultPanelVisible {
            resultPanel.isHidden = false
            resultPanelVisible = true
            updateHeight()
        }
        resultErrorLabel.text = message
        resultErrorLabel.isHidden = false
        // Generic errors never offer the upgrade CTA; only the quota error does.
        upgradeBtn.isHidden = true
    }

    /// Route an API error to a localized message. A daily-quota hit gets the
    /// upgrade button; not logged in / session expired get the same button
    /// as "Open TransKey" so the user can log in; the rest is a plain red
    /// message. APIClient (shared with the share extension) keeps English
    /// text, so the case is mapped to a `KB` key here.
    private func handleRequestError(_ error: Error) {
        guard let apiError = error as? APIError else {
            showResultError(error.localizedDescription)
            return
        }
        showResultError(KB.t(apiError.messageKey))
        switch apiError.action {
        case .upgrade: showResultAction(title: KB.t("upgradeUnlimited"), url: "transkey://upgrade")
        case .openApp: showResultAction(title: KB.t("openTransKey"), url: "transkey://")
        case .none: break
        }
    }

    /// Show the error panel's button with this title and destination. Both
    /// are set every time, so the quota case always gets its own title back.
    private func showResultAction(title: String, url: String) {
        upgradeBtn.setTitle(title, for: .normal)
        upgradeBtnURL = url
        upgradeBtn.isHidden = false
    }

    @objc private func upgradeTapped() {
        openHostApp(upgradeBtnURL)
    }

    /// Open a host-app URL from the keyboard extension. extensionContext.open is
    /// unreliable for keyboards, so walk the responder chain to UIApplication
    /// and call open(_:) there (the standard keyboard-extension pattern).
    private func openHostApp(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }
        var responder: UIResponder? = self
        while let r = responder {
            if let app = r as? UIApplication {
                app.open(url, options: [:], completionHandler: nil)
                return
            }
            responder = r.next
        }
    }

    private func extractTranslation(_ json: [String: Any]) -> String {
        return json["translation"] as? String
            ?? json["result"] as? String
            ?? json["summary"] as? String
            ?? json["explanation"] as? String
            ?? json["refined"] as? String
            ?? ""
    }
}

/// Passive key surface that forwards raw touches to the controller, so every
/// key shares one touch pipeline (slide between keys, multi-touch rollover,
/// long-press) exactly like the system keyboard.
final class KeyAreaView: UIView {
    weak var owner: KeyboardViewController?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        owner?.keysTouchesBegan(touches)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        owner?.keysTouchesMoved(touches)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        owner?.keysTouchesEnded(touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        owner?.keysTouchesCancelled(touches)
    }
}

/// Opt in to system key-click sounds; without this conformance
/// UIDevice.playInputClick() is silently ignored for the extension.
extension UIInputView: @retroactive UIInputViewAudioFeedback {
    public var enableInputClicksWhenVisible: Bool { true }
}

/// In-app-language localization for the keyboard extension. The keyboard must
/// follow the language the user picked INSIDE the app (mirrored to the App
/// Group as `tk_ui_lang` by AppGroupBridge.saveUiLang), NOT the iOS device
/// language - so the system Bundle/NSLocalizedString (which follows the
/// device) can't be used. This small manual table keyed by the app's UI
/// language does it; English is the fallback for any missing language/key.
enum KB {
    /// The app's current UI language. Prefer the mirrored app choice, then the
    /// device language (if shipped), then English.
    static var lang: String {
        let stored = AppGroupStore.shared.uiLang
        if !stored.isEmpty, table[stored] != nil { return stored }
        let device = Locale.preferredLanguages.first.map { String($0.prefix(2)) } ?? "en"
        return table[device] != nil ? device : "en"
    }

    static func t(_ key: String) -> String {
        let l = lang
        return table[l]?[key] ?? extra[l]?[key] ?? table["en"]?[key] ?? extra["en"]?[key] ?? key
    }

    /// Later additions, kept apart from the one-line-per-locale table above.
    private static let extra: [String: [String: String]] = [
        "en": ["emptyResult": "No result came back. Tap again.", "textChanged": "The text changed while processing. Tap again.", "noFieldText": "No text in the input field.", "clipboardEmpty": "Nothing copied yet. Copy the message you want to translate first.", "openTransKey": "Open TransKey", "upgradeUnlimited": "Upgrade for unlimited", "errNotLoggedIn": "Please log in to TransKey.", "errSessionExpired": "Session expired. Open TransKey to log in again.", "errFeatureDisabled": "This feature requires a paid plan.", "errDeviceLimit": "Too many devices on the free plan. Please upgrade.", "errQuota": "Daily quota exceeded. Try again tomorrow or upgrade.", "errRateLimited": "Too many requests. Please wait a moment.", "errTooLong": "The text is too long.", "errMaintenance": "The server is under maintenance. Please try again later.", "errNetwork": "Could not connect. Check your internet and try again.", "errGeneric": "Something went wrong. Please try again."],
        "vi": ["emptyResult": "Chưa nhận được kết quả. Hãy nhấn lại.", "textChanged": "Nội dung đã thay đổi trong lúc xử lý. Hãy nhấn lại.", "noFieldText": "Chưa có chữ nào trong ô nhập.", "clipboardEmpty": "Chưa có chữ nào được sao chép. Hãy copy tin nhắn cần dịch trước.", "openTransKey": "Mở TransKey", "upgradeUnlimited": "Nâng cấp để dùng không giới hạn", "errNotLoggedIn": "Vui lòng đăng nhập vào TransKey.", "errSessionExpired": "Phiên đăng nhập đã hết hạn. Mở TransKey để đăng nhập lại.", "errFeatureDisabled": "Tính năng này cần gói trả phí.", "errDeviceLimit": "Gói miễn phí đang dùng trên quá nhiều thiết bị. Hãy nâng cấp.", "errQuota": "Bạn đã dùng hết lượt hôm nay. Hãy thử lại vào ngày mai hoặc nâng cấp.", "errRateLimited": "Bạn thao tác quá nhanh. Vui lòng đợi một chút.", "errTooLong": "Nội dung quá dài.", "errMaintenance": "Hệ thống đang bảo trì. Vui lòng thử lại sau.", "errNetwork": "Không kết nối được. Hãy kiểm tra mạng rồi thử lại.", "errGeneric": "Đã có lỗi xảy ra. Vui lòng thử lại."],
        "ar": ["emptyResult": "لم تصل أي نتيجة. اضغط مرة أخرى.", "textChanged": "تغيّر النص أثناء المعالجة. اضغط مرة أخرى.", "noFieldText": "لا يوجد نص في حقل الإدخال.", "clipboardEmpty": "لم يتم نسخ أي شيء بعد. انسخ الرسالة التي تريد ترجمتها أولًا.", "openTransKey": "فتح TransKey", "upgradeUnlimited": "قم بالترقية للاستخدام غير المحدود", "errNotLoggedIn": "يرجى تسجيل الدخول إلى TransKey.", "errSessionExpired": "انتهت الجلسة. افتح TransKey لتسجيل الدخول مرة أخرى.", "errFeatureDisabled": "هذه الميزة تتطلب خطة مدفوعة.", "errDeviceLimit": "عدد كبير جدًا من الأجهزة على الخطة المجانية. يرجى الترقية.", "errQuota": "تم تجاوز الحصة اليومية. حاول غدًا أو قم بالترقية.", "errRateLimited": "طلبات كثيرة جدًا. يرجى الانتظار قليلًا.", "errTooLong": "النص طويل جدًا.", "errMaintenance": "الخادم قيد الصيانة. يرجى المحاولة لاحقًا.", "errNetwork": "تعذّر الاتصال. تحقق من الإنترنت وحاول مرة أخرى.", "errGeneric": "حدث خطأ ما. يرجى المحاولة مرة أخرى."],
        "de": ["emptyResult": "Kein Ergebnis erhalten. Tippe erneut.", "textChanged": "Der Text wurde während der Verarbeitung geändert. Tippe erneut.", "noFieldText": "Kein Text im Eingabefeld.", "clipboardEmpty": "Noch nichts kopiert. Kopiere zuerst die Nachricht, die du übersetzen möchtest.", "openTransKey": "TransKey öffnen", "upgradeUnlimited": "Upgrade für unbegrenzte Nutzung", "errNotLoggedIn": "Bitte melde dich bei TransKey an.", "errSessionExpired": "Sitzung abgelaufen. Öffne TransKey, um dich erneut anzumelden.", "errFeatureDisabled": "Diese Funktion erfordert einen kostenpflichtigen Plan.", "errDeviceLimit": "Zu viele Geräte im kostenlosen Plan. Bitte upgraden.", "errQuota": "Tageskontingent aufgebraucht. Versuche es morgen erneut oder upgrade.", "errRateLimited": "Zu viele Anfragen. Bitte warte einen Moment.", "errTooLong": "Der Text ist zu lang.", "errMaintenance": "Der Server wird gewartet. Bitte versuche es später erneut.", "errNetwork": "Keine Verbindung. Prüfe dein Internet und versuche es erneut.", "errGeneric": "Etwas ist schiefgelaufen. Bitte versuche es erneut."],
        "es": ["emptyResult": "No llegó ningún resultado. Toca de nuevo.", "textChanged": "El texto cambió durante el proceso. Toca de nuevo.", "noFieldText": "No hay texto en el campo de entrada.", "clipboardEmpty": "Aún no has copiado nada. Copia primero el mensaje que quieres traducir.", "openTransKey": "Abrir TransKey", "upgradeUnlimited": "Mejora para uso ilimitado", "errNotLoggedIn": "Inicia sesión en TransKey.", "errSessionExpired": "La sesión ha caducado. Abre TransKey para iniciar sesión de nuevo.", "errFeatureDisabled": "Esta función requiere un plan de pago.", "errDeviceLimit": "Demasiados dispositivos en el plan gratuito. Mejora tu plan.", "errQuota": "Has superado la cuota diaria. Inténtalo mañana o mejora tu plan.", "errRateLimited": "Demasiadas solicitudes. Espera un momento.", "errTooLong": "El texto es demasiado largo.", "errMaintenance": "El servidor está en mantenimiento. Inténtalo más tarde.", "errNetwork": "No se pudo conectar. Revisa tu conexión a internet e inténtalo de nuevo.", "errGeneric": "Algo salió mal. Inténtalo de nuevo."],
        "fr": ["emptyResult": "Aucun résultat reçu. Appuyez à nouveau.", "textChanged": "Le texte a changé pendant le traitement. Appuyez à nouveau.", "noFieldText": "Aucun texte dans le champ de saisie.", "clipboardEmpty": "Rien n'a encore été copié. Copiez d'abord le message à traduire.", "openTransKey": "Ouvrir TransKey", "upgradeUnlimited": "Passer à l'illimité", "errNotLoggedIn": "Veuillez vous connecter à TransKey.", "errSessionExpired": "Session expirée. Ouvrez TransKey pour vous reconnecter.", "errFeatureDisabled": "Cette fonctionnalité nécessite un forfait payant.", "errDeviceLimit": "Trop d'appareils sur le forfait gratuit. Veuillez passer à un forfait supérieur.", "errQuota": "Quota quotidien dépassé. Réessayez demain ou passez à un forfait supérieur.", "errRateLimited": "Trop de requêtes. Veuillez patienter un instant.", "errTooLong": "Le texte est trop long.", "errMaintenance": "Le serveur est en maintenance. Veuillez réessayer plus tard.", "errNetwork": "Connexion impossible. Vérifiez votre connexion Internet et réessayez.", "errGeneric": "Une erreur s'est produite. Veuillez réessayer."],
        "id": ["emptyResult": "Tidak ada hasil. Ketuk lagi.", "textChanged": "Teks berubah saat diproses. Ketuk lagi.", "noFieldText": "Tidak ada teks di kolom input.", "clipboardEmpty": "Belum ada yang disalin. Salin dulu pesan yang ingin diterjemahkan.", "openTransKey": "Buka TransKey", "upgradeUnlimited": "Upgrade untuk tanpa batas", "errNotLoggedIn": "Silakan masuk ke TransKey.", "errSessionExpired": "Sesi berakhir. Buka TransKey untuk masuk lagi.", "errFeatureDisabled": "Fitur ini memerlukan paket berbayar.", "errDeviceLimit": "Terlalu banyak perangkat di paket gratis. Silakan upgrade.", "errQuota": "Kuota harian habis. Coba lagi besok atau upgrade.", "errRateLimited": "Terlalu banyak permintaan. Tunggu sebentar.", "errTooLong": "Teks terlalu panjang.", "errMaintenance": "Server sedang dalam pemeliharaan. Coba lagi nanti.", "errNetwork": "Tidak dapat terhubung. Periksa internet lalu coba lagi.", "errGeneric": "Terjadi kesalahan. Silakan coba lagi."],
        "it": ["emptyResult": "Nessun risultato ricevuto. Tocca di nuovo.", "textChanged": "Il testo è cambiato durante l\u{2019}elaborazione. Tocca di nuovo.", "noFieldText": "Nessun testo nel campo di inserimento.", "clipboardEmpty": "Non hai ancora copiato nulla. Copia prima il messaggio da tradurre.", "openTransKey": "Apri TransKey", "upgradeUnlimited": "Passa all'uso illimitato", "errNotLoggedIn": "Accedi a TransKey.", "errSessionExpired": "Sessione scaduta. Apri TransKey per accedere di nuovo.", "errFeatureDisabled": "Questa funzione richiede un piano a pagamento.", "errDeviceLimit": "Troppi dispositivi nel piano gratuito. Passa a un piano superiore.", "errQuota": "Quota giornaliera superata. Riprova domani o passa a un piano superiore.", "errRateLimited": "Troppe richieste. Attendi un momento.", "errTooLong": "Il testo è troppo lungo.", "errMaintenance": "Il server è in manutenzione. Riprova più tardi.", "errNetwork": "Impossibile connettersi. Controlla la connessione e riprova.", "errGeneric": "Si è verificato un errore. Riprova."],
        "ja": ["emptyResult": "結果を取得できませんでした。もう一度タップしてください。", "textChanged": "処理中にテキストが変更されました。もう一度タップしてください。", "noFieldText": "入力欄にテキストがありません。", "clipboardEmpty": "まだ何もコピーされていません。翻訳したいメッセージを先にコピーしてください。", "openTransKey": "TransKeyを開く", "upgradeUnlimited": "アップグレードで無制限に", "errNotLoggedIn": "TransKeyにログインしてください。", "errSessionExpired": "セッションの有効期限が切れました。TransKeyを開いて再度ログインしてください。", "errFeatureDisabled": "この機能は有料プランが必要です。", "errDeviceLimit": "無料プランのデバイス数が上限を超えています。アップグレードしてください。", "errQuota": "1日の上限に達しました。明日もう一度お試しいただくか、アップグレードしてください。", "errRateLimited": "リクエストが多すぎます。しばらくお待ちください。", "errTooLong": "テキストが長すぎます。", "errMaintenance": "サーバーはメンテナンス中です。しばらくしてからお試しください。", "errNetwork": "接続できませんでした。インターネット接続を確認して、もう一度お試しください。", "errGeneric": "問題が発生しました。もう一度お試しください。"],
        "ko": ["emptyResult": "결과를 받지 못했습니다. 다시 탭하세요.", "textChanged": "처리 중에 텍스트가 변경되었습니다. 다시 탭하세요.", "noFieldText": "입력란에 텍스트가 없습니다.", "clipboardEmpty": "아직 복사한 내용이 없습니다. 번역할 메시지를 먼저 복사하세요.", "openTransKey": "TransKey 열기", "upgradeUnlimited": "업그레이드하고 무제한 사용", "errNotLoggedIn": "TransKey에 로그인하세요.", "errSessionExpired": "세션이 만료되었습니다. TransKey를 열어 다시 로그인하세요.", "errFeatureDisabled": "이 기능은 유료 요금제가 필요합니다.", "errDeviceLimit": "무료 요금제의 기기 수가 너무 많습니다. 업그레이드하세요.", "errQuota": "일일 한도를 초과했습니다. 내일 다시 시도하거나 업그레이드하세요.", "errRateLimited": "요청이 너무 많습니다. 잠시 기다려 주세요.", "errTooLong": "텍스트가 너무 깁니다.", "errMaintenance": "서버 점검 중입니다. 나중에 다시 시도하세요.", "errNetwork": "연결할 수 없습니다. 인터넷을 확인하고 다시 시도하세요.", "errGeneric": "문제가 발생했습니다. 다시 시도하세요."],
        "pt": ["emptyResult": "Nenhum resultado recebido. Toque novamente.", "textChanged": "O texto mudou durante o processamento. Toque novamente.", "noFieldText": "Não há texto no campo de entrada.", "clipboardEmpty": "Nada foi copiado ainda. Copie primeiro a mensagem que deseja traduzir.", "openTransKey": "Abrir o TransKey", "upgradeUnlimited": "Faça upgrade para uso ilimitado", "errNotLoggedIn": "Faça login no TransKey.", "errSessionExpired": "A sessão expirou. Abra o TransKey para entrar novamente.", "errFeatureDisabled": "Este recurso requer um plano pago.", "errDeviceLimit": "Dispositivos demais no plano gratuito. Faça upgrade.", "errQuota": "Cota diária excedida. Tente amanhã ou faça upgrade.", "errRateLimited": "Muitas solicitações. Aguarde um momento.", "errTooLong": "O texto é longo demais.", "errMaintenance": "O servidor está em manutenção. Tente novamente mais tarde.", "errNetwork": "Não foi possível conectar. Verifique sua internet e tente novamente.", "errGeneric": "Algo deu errado. Tente novamente."],
        "ru": ["emptyResult": "Результат не получен. Нажмите ещё раз.", "textChanged": "Текст изменился во время обработки. Нажмите ещё раз.", "noFieldText": "В поле ввода нет текста.", "clipboardEmpty": "Вы ещё ничего не скопировали. Сначала скопируйте сообщение для перевода.", "openTransKey": "Открыть TransKey", "upgradeUnlimited": "Перейти на безлимит", "errNotLoggedIn": "Войдите в TransKey.", "errSessionExpired": "Сеанс истёк. Откройте TransKey, чтобы войти снова.", "errFeatureDisabled": "Эта функция доступна только на платном тарифе.", "errDeviceLimit": "Слишком много устройств на бесплатном тарифе. Перейдите на платный.", "errQuota": "Дневной лимит исчерпан. Попробуйте завтра или перейдите на платный тариф.", "errRateLimited": "Слишком много запросов. Подождите немного.", "errTooLong": "Текст слишком длинный.", "errMaintenance": "Сервер на обслуживании. Попробуйте позже.", "errNetwork": "Не удалось подключиться. Проверьте интернет и попробуйте снова.", "errGeneric": "Что-то пошло не так. Попробуйте снова."],
        "th": ["emptyResult": "ไม่ได้รับผลลัพธ์ แตะอีกครั้ง", "textChanged": "ข้อความเปลี่ยนระหว่างประมวลผล แตะอีกครั้ง", "noFieldText": "ไม่มีข้อความในช่องพิมพ์", "clipboardEmpty": "ยังไม่ได้คัดลอกอะไร คัดลอกข้อความที่ต้องการแปลก่อน", "openTransKey": "เปิด TransKey", "upgradeUnlimited": "อัปเกรดเพื่อใช้งานไม่จำกัด", "errNotLoggedIn": "โปรดเข้าสู่ระบบ TransKey", "errSessionExpired": "เซสชันหมดอายุ เปิด TransKey เพื่อเข้าสู่ระบบอีกครั้ง", "errFeatureDisabled": "ฟีเจอร์นี้ต้องใช้แพ็กเกจแบบชำระเงิน", "errDeviceLimit": "แพ็กเกจฟรีมีอุปกรณ์มากเกินไป โปรดอัปเกรด", "errQuota": "ใช้โควตารายวันครบแล้ว ลองอีกครั้งพรุ่งนี้หรืออัปเกรด", "errRateLimited": "มีคำขอมากเกินไป โปรดรอสักครู่", "errTooLong": "ข้อความยาวเกินไป", "errMaintenance": "เซิร์ฟเวอร์อยู่ระหว่างปรับปรุง โปรดลองอีกครั้งภายหลัง", "errNetwork": "เชื่อมต่อไม่ได้ ตรวจสอบอินเทอร์เน็ตแล้วลองอีกครั้ง", "errGeneric": "เกิดข้อผิดพลาด โปรดลองอีกครั้ง"],
        "zh": ["emptyResult": "未收到结果，请再点一次。", "textChanged": "处理过程中文本已更改，请再点一次。", "noFieldText": "输入框中没有文字。", "clipboardEmpty": "还没有复制任何内容。请先复制要翻译的消息。", "openTransKey": "打开 TransKey", "upgradeUnlimited": "升级以无限使用", "errNotLoggedIn": "请登录 TransKey。", "errSessionExpired": "登录已过期。请打开 TransKey 重新登录。", "errFeatureDisabled": "此功能需要付费套餐。", "errDeviceLimit": "免费套餐的设备过多，请升级。", "errQuota": "今日额度已用完。请明天再试或升级。", "errRateLimited": "请求过多，请稍候。", "errTooLong": "文本过长。", "errMaintenance": "服务器正在维护，请稍后再试。", "errNetwork": "无法连接。请检查网络后重试。", "errGeneric": "出现问题，请重试。"],
    ]

    private static let table: [String: [String: String]] = [
        "en": ["translate": "Translate", "reply": "Reply", "refine": "Refine", "undo": "Undo", "processing": "Processing…", "translation": "Translation", "close": "Close", "typingLanguage": "Typing language", "translationLanguage": "Translation language", "done": "Done", "swap": "⇄ Swap", "chooseTypingLanguage": "Choose the language you want to type", "sourceLanguage": "Source language", "translateTo": "Translate to", "autoDetect": "Auto detect", "enableFullAccess": "Enable Full Access", "fullAccessInfo": "Translate, Reply and Refine need Full Access. Turn it on:\nSettings → General → Keyboard → Keyboards → TransKey → Allow Full Access", "guideTitle": "Using the translate keyboard", "guideClipboard": "Copy their message, then tap to see what it says.", "guideReply": "Type your reply, then tap to translate it before sending.", "guideRefine": "Polish your text so it reads smoothly.", "gotIt": "Got it", "copy": "Copy", "copied": "Copied", "scamHigh": "Warning: this message shows signs of a scam", "scamLow": "Caution: this message could be a scam", "scamHint": "Be careful before replying, clicking links, or sending money."],
        "vi": ["translate": "Dịch", "reply": "Trả lời", "refine": "Trau chuốt", "undo": "Hoàn tác", "processing": "Đang xử lý…", "translation": "Bản dịch", "close": "Đóng", "typingLanguage": "Ngôn ngữ gõ phím", "translationLanguage": "Ngôn ngữ dịch", "done": "Xong", "swap": "⇄ Đổi chiều", "chooseTypingLanguage": "Chọn ngôn ngữ bạn muốn gõ", "sourceLanguage": "Ngôn ngữ nguồn", "translateTo": "Dịch sang", "autoDetect": "Tự nhận diện", "enableFullAccess": "Bật Toàn quyền truy cập", "fullAccessInfo": "Dịch, Trả lời và Trau chuốt cần Toàn quyền truy cập. Bật tại:\nCài đặt → Cài đặt chung → Bàn phím → Bàn phím → TransKey → Cho phép Toàn quyền truy cập", "guideTitle": "Cách dùng bàn phím dịch", "guideClipboard": "Copy tin nhắn của họ rồi nhấn để xem nội dung bằng ngôn ngữ của bạn.", "guideReply": "Gõ câu trả lời của bạn rồi nhấn để dịch trước khi gửi.", "guideRefine": "Trau chuốt câu chữ cho mượt mà, tự nhiên hơn.", "gotIt": "Đã hiểu", "copy": "Copy", "copied": "Đã copy", "scamHigh": "Cảnh báo: tin nhắn có dấu hiệu lừa đảo", "scamLow": "Thận trọng: tin nhắn này có thể là lừa đảo", "scamHint": "Hãy cẩn thận trước khi trả lời, bấm liên kết hay chuyển tiền."],
        "ar": ["translate": "ترجمة", "reply": "رد", "refine": "تحسين", "undo": "تراجع", "processing": "جارٍ المعالجة…", "translation": "الترجمة", "close": "إغلاق", "typingLanguage": "لغة الكتابة", "translationLanguage": "لغة الترجمة", "done": "تم", "swap": "⇄ تبديل", "chooseTypingLanguage": "اختر اللغة التي تريد الكتابة بها", "sourceLanguage": "اللغة المصدر", "translateTo": "الترجمة إلى", "autoDetect": "اكتشاف تلقائي", "enableFullAccess": "تفعيل الوصول الكامل", "fullAccessInfo": "الترجمة والرد والتحسين تتطلب الوصول الكامل. فعّله من:\nالإعدادات ← عام ← لوحة المفاتيح ← لوحات المفاتيح ← TransKey ← السماح بالوصول الكامل", "guideTitle": "استخدام لوحة الترجمة", "guideClipboard": "انسخ رسالتهم ثم اضغط لرؤية معناها بلغتك.", "guideReply": "اكتب ردك ثم اضغط لترجمته قبل الإرسال.", "guideRefine": "حسّن نصك ليصبح أكثر سلاسة وطبيعية.", "gotIt": "فهمت", "copy": "نسخ", "copied": "تم النسخ", "scamHigh": "تحذير: تظهر على هذه الرسالة علامات احتيال", "scamLow": "تنبيه: قد تكون هذه الرسالة عملية احتيال", "scamHint": "كن حذرًا قبل الرد أو النقر على الروابط أو إرسال الأموال."],
        "de": ["translate": "Übersetzen", "reply": "Antworten", "refine": "Verfeinern", "undo": "Rückgängig", "processing": "Wird verarbeitet…", "translation": "Übersetzung", "close": "Schließen", "typingLanguage": "Tippsprache", "translationLanguage": "Übersetzungssprache", "done": "Fertig", "swap": "⇄ Tauschen", "chooseTypingLanguage": "Wähle die Sprache zum Tippen", "sourceLanguage": "Ausgangssprache", "translateTo": "Übersetzen nach", "autoDetect": "Automatisch erkennen", "enableFullAccess": "Vollzugriff aktivieren", "fullAccessInfo": "Übersetzen, Antworten und Verfeinern benötigen Vollzugriff. So aktivierst du ihn:\nEinstellungen → Allgemein → Tastatur → Tastaturen → TransKey → Vollzugriff erlauben", "guideTitle": "Übersetzungstastatur verwenden", "guideClipboard": "Kopiere ihre Nachricht und tippe, um sie in deiner Sprache zu lesen.", "guideReply": "Tippe deine Antwort und tippe dann, um sie vor dem Senden zu übersetzen.", "guideRefine": "Verfeinere deinen Text, damit er natürlich klingt.", "gotIt": "Verstanden", "copy": "Kopieren", "copied": "Kopiert", "scamHigh": "Warnung: Diese Nachricht zeigt Anzeichen von Betrug", "scamLow": "Vorsicht: Diese Nachricht könnte Betrug sein", "scamHint": "Sei vorsichtig, bevor du antwortest, Links anklickst oder Geld sendest."],
        "es": ["translate": "Traducir", "reply": "Responder", "refine": "Pulir", "undo": "Deshacer", "processing": "Procesando…", "translation": "Traducción", "close": "Cerrar", "typingLanguage": "Idioma de escritura", "translationLanguage": "Idioma de traducción", "done": "Listo", "swap": "⇄ Cambiar", "chooseTypingLanguage": "Elige el idioma que quieres escribir", "sourceLanguage": "Idioma de origen", "translateTo": "Traducir a", "autoDetect": "Detección automática", "enableFullAccess": "Activar Acceso completo", "fullAccessInfo": "Traducir, Responder y Pulir necesitan Acceso completo. Actívalo:\nAjustes → General → Teclado → Teclados → TransKey → Permitir acceso completo", "guideTitle": "Cómo usar el teclado de traducción", "guideClipboard": "Copia su mensaje y toca para verlo en tu idioma.", "guideReply": "Escribe tu respuesta y toca para traducirla antes de enviarla.", "guideRefine": "Pule tu texto para que se lea con naturalidad.", "gotIt": "Entendido", "copy": "Copiar", "copied": "Copiado", "scamHigh": "Advertencia: este mensaje muestra señales de estafa", "scamLow": "Precaución: este mensaje podría ser una estafa", "scamHint": "Ten cuidado antes de responder, hacer clic en enlaces o enviar dinero."],
        "fr": ["translate": "Traduire", "reply": "Répondre", "refine": "Peaufiner", "undo": "Annuler", "processing": "Traitement…", "translation": "Traduction", "close": "Fermer", "typingLanguage": "Langue de saisie", "translationLanguage": "Langue de traduction", "done": "Terminé", "swap": "⇄ Inverser", "chooseTypingLanguage": "Choisissez la langue de saisie", "sourceLanguage": "Langue source", "translateTo": "Traduire vers", "autoDetect": "Détection auto", "enableFullAccess": "Activer l'accès complet", "fullAccessInfo": "Traduire, Répondre et Peaufiner nécessitent l'accès complet. Activez-le :\nRéglages → Général → Clavier → Claviers → TransKey → Autoriser l'accès complet", "guideTitle": "Utiliser le clavier de traduction", "guideClipboard": "Copiez leur message, puis appuyez pour le lire dans votre langue.", "guideReply": "Saisissez votre réponse, puis appuyez pour la traduire avant l'envoi.", "guideRefine": "Peaufinez votre texte pour qu'il soit fluide et naturel.", "gotIt": "Compris", "copy": "Copier", "copied": "Copié", "scamHigh": "Avertissement : ce message présente des signes d'arnaque", "scamLow": "Prudence : ce message pourrait être une arnaque", "scamHint": "Soyez prudent avant de répondre, cliquer sur un lien ou envoyer de l'argent."],
        "id": ["translate": "Terjemahkan", "reply": "Balas", "refine": "Perhalus", "undo": "Urungkan", "processing": "Memproses…", "translation": "Terjemahan", "close": "Tutup", "typingLanguage": "Bahasa ketik", "translationLanguage": "Bahasa terjemahan", "done": "Selesai", "swap": "⇄ Tukar", "chooseTypingLanguage": "Pilih bahasa yang ingin diketik", "sourceLanguage": "Bahasa sumber", "translateTo": "Terjemahkan ke", "autoDetect": "Deteksi otomatis", "enableFullAccess": "Aktifkan Akses Penuh", "fullAccessInfo": "Terjemahkan, Balas, dan Perhalus memerlukan Akses Penuh. Aktifkan di:\nPengaturan → Umum → Keyboard → Keyboard → TransKey → Izinkan Akses Penuh", "guideTitle": "Cara memakai keyboard terjemahan", "guideClipboard": "Salin pesan mereka, lalu ketuk untuk membacanya dalam bahasamu.", "guideReply": "Ketik balasanmu, lalu ketuk untuk menerjemahkannya sebelum dikirim.", "guideRefine": "Perhalus teksmu agar terbaca lebih alami.", "gotIt": "Mengerti", "copy": "Salin", "copied": "Tersalin", "scamHigh": "Peringatan: pesan ini menunjukkan tanda-tanda penipuan", "scamLow": "Hati-hati: pesan ini mungkin penipuan", "scamHint": "Berhati-hatilah sebelum membalas, mengeklik tautan, atau mengirim uang."],
        "it": ["translate": "Traduci", "reply": "Rispondi", "refine": "Rifinisci", "undo": "Annulla", "processing": "Elaborazione…", "translation": "Traduzione", "close": "Chiudi", "typingLanguage": "Lingua di digitazione", "translationLanguage": "Lingua di traduzione", "done": "Fine", "swap": "⇄ Inverti", "chooseTypingLanguage": "Scegli la lingua con cui digitare", "sourceLanguage": "Lingua di origine", "translateTo": "Traduci in", "autoDetect": "Rilevamento automatico", "enableFullAccess": "Abilita Accesso completo", "fullAccessInfo": "Traduci, Rispondi e Rifinisci richiedono l'Accesso completo. Attivalo:\nImpostazioni → Generali → Tastiera → Tastiere → TransKey → Consenti accesso completo", "guideTitle": "Come usare la tastiera di traduzione", "guideClipboard": "Copia il loro messaggio e tocca per leggerlo nella tua lingua.", "guideReply": "Scrivi la tua risposta e tocca per tradurla prima di inviarla.", "guideRefine": "Rifinisci il testo perché scorra in modo naturale.", "gotIt": "Ho capito", "copy": "Copia", "copied": "Copiato", "scamHigh": "Avviso: questo messaggio mostra segni di truffa", "scamLow": "Attenzione: questo messaggio potrebbe essere una truffa", "scamHint": "Fai attenzione prima di rispondere, cliccare link o inviare denaro."],
        "ja": ["translate": "翻訳", "reply": "返信", "refine": "推敲", "undo": "取り消し", "processing": "処理中…", "translation": "翻訳", "close": "閉じる", "typingLanguage": "入力言語", "translationLanguage": "翻訳言語", "done": "完了", "swap": "⇄ 入れ替え", "chooseTypingLanguage": "入力する言語を選択", "sourceLanguage": "元の言語", "translateTo": "翻訳先", "autoDetect": "自動検出", "enableFullAccess": "フルアクセスを許可", "fullAccessInfo": "翻訳・返信・推敲にはフルアクセスが必要です。オンにする:\n設定 → 一般 → キーボード → キーボード → TransKey → フルアクセスを許可", "guideTitle": "翻訳キーボードの使い方", "guideClipboard": "相手のメッセージをコピーして、タップすると自分の言語で読めます。", "guideReply": "返信を入力して、タップすると送信前に翻訳できます。", "guideRefine": "文章を整えて、より自然な表現にします。", "gotIt": "わかりました", "copy": "コピー", "copied": "コピーしました", "scamHigh": "警告：このメッセージには詐欺の兆候があります", "scamLow": "注意：このメッセージは詐欺の可能性があります", "scamHint": "返信・リンクのクリック・送金の前に十分ご注意ください。"],
        "ko": ["translate": "번역", "reply": "답장", "refine": "다듬기", "undo": "실행 취소", "processing": "처리 중…", "translation": "번역", "close": "닫기", "typingLanguage": "입력 언어", "translationLanguage": "번역 언어", "done": "완료", "swap": "⇄ 바꾸기", "chooseTypingLanguage": "입력할 언어를 선택하세요", "sourceLanguage": "원본 언어", "translateTo": "번역 대상", "autoDetect": "자동 감지", "enableFullAccess": "전체 접근 허용", "fullAccessInfo": "번역, 답장, 다듬기에는 전체 접근이 필요합니다. 켜는 방법:\n설정 → 일반 → 키보드 → 키보드 → TransKey → 전체 접근 허용", "guideTitle": "번역 키보드 사용법", "guideClipboard": "상대방 메시지를 복사한 후 누르면 내 언어로 볼 수 있어요.", "guideReply": "답장을 입력한 후 누르면 보내기 전에 번역돼요.", "guideRefine": "문장을 다듬어 더 자연스럽게 만들어요.", "gotIt": "확인", "copy": "복사", "copied": "복사됨", "scamHigh": "경고: 이 메시지는 사기 징후가 있습니다", "scamLow": "주의: 이 메시지는 사기일 수 있습니다", "scamHint": "답장, 링크 클릭, 송금 전에 반드시 주의하세요."],
        "pt": ["translate": "Traduzir", "reply": "Responder", "refine": "Refinar", "undo": "Desfazer", "processing": "Processando…", "translation": "Tradução", "close": "Fechar", "typingLanguage": "Idioma de digitação", "translationLanguage": "Idioma de tradução", "done": "Concluir", "swap": "⇄ Inverter", "chooseTypingLanguage": "Escolha o idioma que deseja digitar", "sourceLanguage": "Idioma de origem", "translateTo": "Traduzir para", "autoDetect": "Detecção automática", "enableFullAccess": "Ativar Acesso total", "fullAccessInfo": "Traduzir, Responder e Refinar precisam de Acesso total. Ative:\nAjustes → Geral → Teclado → Teclados → TransKey → Permitir acesso total", "guideTitle": "Como usar o teclado de tradução", "guideClipboard": "Copie a mensagem deles e toque para ver no seu idioma.", "guideReply": "Digite sua resposta e toque para traduzi-la antes de enviar.", "guideRefine": "Aprimore seu texto para que fique natural.", "gotIt": "Entendi", "copy": "Copiar", "copied": "Copiado", "scamHigh": "Aviso: esta mensagem mostra sinais de golpe", "scamLow": "Cuidado: esta mensagem pode ser um golpe", "scamHint": "Tenha cuidado antes de responder, clicar em links ou enviar dinheiro."],
        "ru": ["translate": "Перевести", "reply": "Ответить", "refine": "Улучшить", "undo": "Отменить", "processing": "Обработка…", "translation": "Перевод", "close": "Закрыть", "typingLanguage": "Язык ввода", "translationLanguage": "Язык перевода", "done": "Готово", "swap": "⇄ Поменять", "chooseTypingLanguage": "Выберите язык для ввода", "sourceLanguage": "Исходный язык", "translateTo": "Перевести на", "autoDetect": "Автоопределение", "enableFullAccess": "Включить полный доступ", "fullAccessInfo": "Перевод, Ответ и Улучшение требуют полного доступа. Включите:\nНастройки → Основные → Клавиатура → Клавиатуры → TransKey → Разрешить полный доступ", "guideTitle": "Как пользоваться клавиатурой перевода", "guideClipboard": "Скопируйте их сообщение и нажмите, чтобы прочитать на своём языке.", "guideReply": "Введите ответ и нажмите, чтобы перевести его перед отправкой.", "guideRefine": "Отшлифуйте текст, чтобы он читался естественно.", "gotIt": "Понятно", "copy": "Копировать", "copied": "Скопировано", "scamHigh": "Предупреждение: это сообщение похоже на мошенничество", "scamLow": "Осторожно: это сообщение может быть мошенничеством", "scamHint": "Будьте осторожны, прежде чем отвечать, переходить по ссылкам или отправлять деньги."],
        "th": ["translate": "แปล", "reply": "ตอบกลับ", "refine": "ขัดเกลา", "undo": "เลิกทำ", "processing": "กำลังประมวลผล…", "translation": "คำแปล", "close": "ปิด", "typingLanguage": "ภาษาที่พิมพ์", "translationLanguage": "ภาษาที่แปล", "done": "เสร็จ", "swap": "⇄ สลับ", "chooseTypingLanguage": "เลือกภาษาที่ต้องการพิมพ์", "sourceLanguage": "ภาษาต้นทาง", "translateTo": "แปลเป็น", "autoDetect": "ตรวจจับอัตโนมัติ", "enableFullAccess": "เปิดการเข้าถึงแบบเต็ม", "fullAccessInfo": "แปล ตอบกลับ และขัดเกลา ต้องใช้การเข้าถึงแบบเต็ม เปิดได้ที่:\nการตั้งค่า → ทั่วไป → แป้นพิมพ์ → แป้นพิมพ์ → TransKey → อนุญาตการเข้าถึงแบบเต็ม", "guideTitle": "วิธีใช้แป้นพิมพ์แปลภาษา", "guideClipboard": "คัดลอกข้อความของอีกฝ่าย แล้วแตะเพื่ออ่านเป็นภาษาของคุณ", "guideReply": "พิมพ์ข้อความตอบกลับ แล้วแตะเพื่อแปลก่อนส่ง", "guideRefine": "ปรับข้อความให้อ่านลื่นและเป็นธรรมชาติ", "gotIt": "เข้าใจแล้ว", "copy": "คัดลอก", "copied": "คัดลอกแล้ว", "scamHigh": "คำเตือน: ข้อความนี้มีสัญญาณของการหลอกลวง", "scamLow": "โปรดระวัง: ข้อความนี้อาจเป็นการหลอกลวง", "scamHint": "โปรดระมัดระวังก่อนตอบกลับ คลิกลิงก์ หรือโอนเงิน"],
        "zh": ["translate": "翻译", "reply": "回复", "refine": "润色", "undo": "撤销", "processing": "处理中…", "translation": "翻译", "close": "关闭", "typingLanguage": "输入语言", "translationLanguage": "翻译语言", "done": "完成", "swap": "⇄ 互换", "chooseTypingLanguage": "选择要输入的语言", "sourceLanguage": "源语言", "translateTo": "翻译为", "autoDetect": "自动检测", "enableFullAccess": "允许完全访问", "fullAccessInfo": "翻译、回复和润色需要完全访问。开启方式:\n设置 → 通用 → 键盘 → 键盘 → TransKey → 允许完全访问", "guideTitle": "翻译键盘使用方法", "guideClipboard": "复制对方的消息，点按即可用你的语言查看。", "guideReply": "输入你的回复，点按即可在发送前翻译。", "guideRefine": "润色你的文字，让它读起来更自然。", "gotIt": "知道了", "copy": "复制", "copied": "已复制", "scamHigh": "警告：这条消息有诈骗迹象", "scamLow": "注意：这条消息可能是诈骗", "scamHint": "在回复、点击链接或转账前请务必小心。"],
    ]
}

// MARK: - Japanese 12-key flick keyboard

/// Shared colors so the flick grid matches the QWERTY keyboard in light/dark.
private enum FlickPalette {
    static let background = UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.17, green: 0.17, blue: 0.18, alpha: 1.0)
            : UIColor(red: 0.82, green: 0.84, blue: 0.86, alpha: 1.0)
    }
    static let keyFill = UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.42, green: 0.42, blue: 0.43, alpha: 1.0)
            : UIColor.white
    }
    static let specialFill = UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.27, green: 0.27, blue: 0.29, alpha: 1.0)
            : UIColor(red: 0.67, green: 0.70, blue: 0.74, alpha: 1.0)
    }
    static let primary = UIColor(red: 0.42, green: 0.39, blue: 1.0, alpha: 1.0)
}

/// The self-contained Japanese 12-key flick grid (フリック入力). Mirrors the
/// Android keyboard_japanese_flick layout: a 5x4 grid where the centre three
/// columns are the ten kana flick keys + the dakuten modifier + the punctuation
/// flick key, flanked by function columns. Every kana produced is fed back into
/// the SAME composing buffer the romaji path uses (via the onKana callback), so
/// henkan / candidates / backspace all reuse the existing engine unchanged.
final class FlickInputView: UIView {

    // Callbacks into the controller (all on the main thread).
    var onKana: ((String) -> Void)?
    var onSymbol: ((String) -> Void)?
    var onBackspace: (() -> Void)?
    var onSpace: (() -> Void)?
    var onReturn: (() -> Void)?
    var onDakuten: (() -> Void)?
    var onSwitchToRomaji: (() -> Void)?
    var onEmoji: (() -> Void)?
    var onTapSound: (() -> Void)?

    /// Show the next-keyboard globe (only when the system offers a switch).
    var showsGlobe = false { didSet { globeButton.isHidden = !showsGlobe; setNeedsLayout() } }

    /// Katakana output mode (the カナ key). Keys keep their hiragana grouping;
    /// only the emitted/displayed character is mapped to katakana.
    private var katakana = false

    let globeButton = UIButton(type: .system)
    private let katakanaButton = UIButton(type: .system)
    private let abcButton = UIButton(type: .system)
    private let emojiButton = UIButton(type: .system)
    private let dakutenButton = UIButton(type: .system)
    private let backspaceButton = UIButton(type: .system)
    private let spaceButton = UIButton(type: .system)
    private let returnButton = UIButton(type: .system)

    /// Hold-to-repeat for the delete key (see [backspaceDown]).
    private var backspaceRepeatTimer: Timer?
    private var backspaceTicks = 0

    /// Delete a whole word. Wired to the controller so a sustained hold on this
    /// layout escalates exactly like the QWERTY one instead of creeping along
    /// one character at a time forever.
    var onBackspaceWord: (() -> Void)?

    deinit { backspaceRepeatTimer?.invalidate() }

    /// (kana flick key, column 0-4, row 0-3).
    private var kanaKeys: [(view: FlickKeyView, col: Int, row: Int)] = []

    // Flick options in direction order [centre, left, up, right, down].
    private static let kanaRows: [(String, Int, Int, [String], Bool)] = [
        ("あ", 1, 0, ["あ", "い", "う", "え", "お"], false),
        ("か", 2, 0, ["か", "き", "く", "け", "こ"], false),
        ("さ", 3, 0, ["さ", "し", "す", "せ", "そ"], false),
        ("た", 1, 1, ["た", "ち", "つ", "て", "と"], false),
        ("な", 2, 1, ["な", "に", "ぬ", "ね", "の"], false),
        ("は", 3, 1, ["は", "ひ", "ふ", "へ", "ほ"], false),
        ("ま", 1, 2, ["ま", "み", "む", "め", "も"], false),
        ("や", 2, 2, ["や", "「", "ゆ", "」", "よ"], false),
        ("ら", 3, 2, ["ら", "り", "る", "れ", "ろ"], false),
        ("わ", 2, 3, ["わ", "を", "ん", "ー", "〜"], false),
        ("、", 3, 3, ["、", "。", "？", "！", "…"], true),
    ]

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        buildKeys()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    private func buildKeys() {
        for spec in Self.kanaRows {
            let key = FlickKeyView(options: spec.3, isPunct: spec.4)
            key.displayTransform = { [weak self] in self?.display($0) ?? $0 }
            key.onTouchDown = { [weak self] in self?.onTapSound?() }
            key.onEmit = { [weak self] raw, isPunct in
                guard let self else { return }
                if isPunct {
                    self.onSymbol?(raw)
                } else {
                    self.onKana?(self.display(raw))
                }
            }
            addSubview(key)
            kanaKeys.append((key, spec.1, spec.2))
        }

        configureFn(katakanaButton, title: "カナ", action: #selector(katakanaTapped))
        configureFn(abcButton, title: "ABC", action: #selector(abcTapped))
        configureFn(emojiButton, title: "☺", action: #selector(emojiTapped))
        emojiButton.titleLabel?.font = .systemFont(ofSize: 22)
        configureFn(dakutenButton, title: "小゛゜", action: #selector(dakutenTapped))
        configureFn(spaceButton, title: "空白", action: #selector(spaceTapped))
        configureFn(returnButton, title: "改行", action: #selector(returnTapped))

        backspaceButton.setImage(UIImage(systemName: "delete.left"), for: .normal)
        backspaceButton.tintColor = .label
        styleFnButton(backspaceButton)
        // Delete on touch DOWN and repeat while held, like the QWERTY layout
        // and every system keyboard. On .touchUpInside alone this key did
        // nothing until the finger lifted, and holding it deleted exactly one
        // character - the flick keyboard's single worst piece of feel.
        backspaceButton.addTarget(self, action: #selector(backspaceDown), for: .touchDown)
        backspaceButton.addTarget(
            self, action: #selector(backspaceUp),
            for: [.touchUpInside, .touchUpOutside, .touchCancel],
        )
        addSubview(backspaceButton)

        globeButton.setImage(UIImage(systemName: "globe"), for: .normal)
        globeButton.tintColor = .label
        styleFnButton(globeButton)
        globeButton.isHidden = true
        addSubview(globeButton)
    }

    private func configureFn(_ btn: UIButton, title: String, action: Selector) {
        btn.setTitle(title, for: .normal)
        btn.setTitleColor(.label, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 16)
        btn.titleLabel?.adjustsFontSizeToFitWidth = true
        btn.titleLabel?.minimumScaleFactor = 0.7
        styleFnButton(btn)
        btn.addTarget(self, action: action, for: .touchUpInside)
        addSubview(btn)
    }

    private func styleFnButton(_ btn: UIButton) {
        btn.backgroundColor = FlickPalette.specialFill
        btn.layer.cornerRadius = 5
    }

    // MARK: Katakana mapping

    /// Map a hiragana string to katakana when katakana mode is on; punctuation
    /// and the long-vowel mark are left untouched (they share both scripts).
    private func display(_ s: String) -> String {
        guard katakana else { return s }
        var out = ""
        for sc in s.unicodeScalars {
            if sc.value >= 0x3041, sc.value <= 0x3096, let k = UnicodeScalar(sc.value + 0x60) {
                out.unicodeScalars.append(k)
            } else {
                out.unicodeScalars.append(sc)
            }
        }
        return out
    }

    // MARK: Actions

    @objc private func katakanaTapped() {
        onTapSound?()
        katakana.toggle()
        katakanaButton.setTitle(katakana ? "かな" : "カナ", for: .normal)
        // Repaint every key's centre label + any open preview in the new script.
        kanaKeys.forEach { $0.view.refreshLabel() }
    }

    @objc private func abcTapped() { onTapSound?(); onSwitchToRomaji?() }
    @objc private func emojiTapped() { onTapSound?(); onEmoji?() }
    @objc private func dakutenTapped() { onTapSound?(); onDakuten?() }
    @objc private func backspaceDown() {
        onTapSound?()
        onBackspace?()
        backspaceRepeatTimer?.invalidate()
        backspaceTicks = 0
        // Same cadence AND the same acceleration as the QWERTY backspace and
        // Android, so a hold of a given length removes the same amount of text
        // on every keyboard. This layout used to sit at a flat 0.1 s forever.
        backspaceRepeatTimer = Timer.scheduledTimer(
            withTimeInterval: KeyboardViewController.backspaceFirstDelay, repeats: false
        ) { [weak self] _ in
            guard let self else { return }
            self.backspaceRepeatTimer = Timer.scheduledTimer(
                withTimeInterval: KeyboardViewController.backspaceInterval, repeats: true
            ) { [weak self] _ in
                guard let self else { return }
                self.backspaceTicks += 1
                if self.backspaceTicks <= KeyboardViewController.backspaceAccelAfter {
                    self.onBackspace?()
                } else if self.backspaceTicks % 2 == 0 {
                    self.onBackspaceWord?()
                }
            }
        }
    }

    @objc private func backspaceUp() {
        backspaceRepeatTimer?.invalidate()
        backspaceRepeatTimer = nil
    }

    /// Stop the delete repeat from outside a touch. The controller keeps this
    /// view alive across keyboard dismissals, so without an external cancel a
    /// held delete kept firing after the keyboard was gone.
    func cancelAllGestures() { backspaceUp() }

    @objc private func spaceTapped() { onTapSound?(); onSpace?() }
    @objc private func returnTapped() { onTapSound?(); onReturn?() }

    // MARK: Layout (5 columns x 4 rows; return + globe span two rows)

    override func layoutSubviews() {
        super.layoutSubviews()
        let cols: CGFloat = 5, rows: CGFloat = 4
        let gap: CGFloat = 3
        let cw = bounds.width / cols
        let ch = bounds.height / rows

        func cell(_ col: Int, _ row: Int, rowSpan: Int = 1) -> CGRect {
            CGRect(x: CGFloat(col) * cw + gap,
                   y: CGFloat(row) * ch + gap,
                   width: cw - gap * 2,
                   height: ch * CGFloat(rowSpan) - gap * 2)
        }

        for entry in kanaKeys {
            entry.view.frame = cell(entry.col, entry.row)
        }
        dakutenButton.frame = cell(1, 3)

        katakanaButton.frame = cell(0, 0)
        abcButton.frame = cell(0, 1)
        emojiButton.frame = cell(0, 2)
        // The globe (when shown) takes the lower-left cell; otherwise that
        // space is left empty (the ABC key already covers the latin switch).
        globeButton.frame = cell(0, 3)

        backspaceButton.frame = cell(4, 0)
        spaceButton.frame = cell(4, 1)
        returnButton.frame = cell(4, 2, rowSpan: 2)
    }
}

/// One kana flick key: a centre label plus a five-way flick. Touch-down shows a
/// cross preview of the five options; the finger's offset on lift picks one
/// (dead-zone in the middle = the centre kana). Raw options are hiragana; the
/// owning view's displayTransform renders/emits katakana when that mode is on.
final class FlickKeyView: UIView {

    private let options: [String]          // [centre, left, up, right, down]
    private let isPunct: Bool
    var displayTransform: (String) -> String = { $0 }
    var onEmit: ((_ raw: String, _ isPunct: Bool) -> Void)?
    var onTouchDown: (() -> Void)?

    private let label = UILabel()
    private var startPoint: CGPoint = .zero
    private var currentDir = 0
    private var popup: FlickPreviewPopup?

    init(options: [String], isPunct: Bool) {
        self.options = options
        self.isPunct = isPunct
        super.init(frame: .zero)
        backgroundColor = FlickPalette.keyFill
        layer.cornerRadius = 5
        isMultipleTouchEnabled = false
        label.text = options[0]
        label.textAlignment = .center
        label.font = .systemFont(ofSize: 24)
        label.textColor = .label
        label.frame = bounds
        label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(label)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    /// Re-render the centre label (after a katakana toggle).
    func refreshLabel() {
        label.text = displayTransform(options[0])
    }

    // MARK: Flick gesture

    private func direction(for p: CGPoint) -> Int {
        let dx = p.x - startPoint.x
        let dy = p.y - startPoint.y
        if hypot(dx, dy) < 18 { return 0 }          // dead-zone -> centre
        if abs(dx) >= abs(dy) { return dx < 0 ? 1 : 3 }
        return dy < 0 ? 2 : 4
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touches.first else { return }
        startPoint = t.location(in: self)
        currentDir = 0
        backgroundColor = FlickPalette.specialFill
        onTouchDown?()
        showPopup()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touches.first else { return }
        let dir = direction(for: t.location(in: self))
        if dir != currentDir {
            currentDir = dir
            popup?.highlight(dir)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        let dir = touches.first.map { direction(for: $0.location(in: self)) } ?? currentDir
        finish(emit: options[dir])
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        finish(emit: nil)
    }

    private func finish(emit raw: String?) {
        backgroundColor = FlickPalette.keyFill
        popup?.removeFromSuperview()
        popup = nil
        if let raw { onEmit?(raw, isPunct) }
    }

    private func showPopup() {
        popup?.removeFromSuperview()
        let labels = options.map { displayTransform($0) }
        let pop = FlickPreviewPopup(options: labels)
        // Centre the cross over this key, clamped inside the grid so it never
        // runs off the side. It may extend above the grid (UIView doesn't clip)
        // which is fine - it overlaps the suggestion bar like the key preview.
        guard let host = superview else { return }
        var origin = CGPoint(x: frame.midX - pop.bounds.width / 2,
                             y: frame.midY - pop.bounds.height / 2)
        origin.x = max(2, min(origin.x, host.bounds.width - pop.bounds.width - 2))
        pop.frame = CGRect(origin: origin, size: pop.bounds.size)
        pop.highlight(0)
        host.addSubview(pop)
        host.bringSubviewToFront(pop)
        popup = pop
    }
}

/// The five-cell cross shown while a flick key is held; highlights the cell the
/// finger is currently pointing at.
final class FlickPreviewPopup: UIView {

    private var cells: [UIView] = []       // index 0-4 = centre,left,up,right,down
    private let cellSize: CGFloat = 46

    init(options: [String]) {
        super.init(frame: CGRect(x: 0, y: 0, width: 46 * 3, height: 46 * 3))
        backgroundColor = .clear
        // (col, row) for centre,left,up,right,down in a 3x3 grid.
        let pos: [(CGFloat, CGFloat)] = [(1, 1), (0, 1), (1, 0), (2, 1), (1, 2)]
        for (i, opt) in options.enumerated() {
            let c = UIView(frame: CGRect(x: pos[i].0 * cellSize, y: pos[i].1 * cellSize,
                                         width: cellSize, height: cellSize))
            c.backgroundColor = FlickPalette.specialFill
            c.layer.cornerRadius = 6
            c.layer.shadowColor = UIColor.black.cgColor
            c.layer.shadowOpacity = 0.25
            c.layer.shadowOffset = CGSize(width: 0, height: 1)
            c.layer.shadowRadius = 3
            let l = UILabel(frame: c.bounds)
            l.text = opt
            l.textAlignment = .center
            l.font = .systemFont(ofSize: 24)
            l.textColor = .label
            c.addSubview(l)
            addSubview(c)
            cells.append(c)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    func highlight(_ dir: Int) {
        for (i, c) in cells.enumerated() {
            c.backgroundColor = i == dir ? FlickPalette.primary : FlickPalette.specialFill
            (c.subviews.first as? UILabel)?.textColor = i == dir ? .white : .label
        }
    }
}

// MARK: - Emoji picker

/// A self-contained emoji grid shown over the keys (the QWERTY emoji key, the
/// flick ☺ key). iOS does not let a third-party keyboard open the system emoji
/// keyboard, so this is our own picker: a scrollable grid plus a bottom bar
/// with the category selector, a key back to the letters (ABC, or あ on the
/// flick keyboard) and a backspace. "Recently used"
/// is the first category, persisted in the App Group. Curated emoji sets keep
/// every glyph valid (no tofu) on the shipped iOS range.
final class EmojiPanelView: UIView, UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {

    var onPick: ((String) -> Void)?
    var onBack: (() -> Void)?
    var onBackspace: (() -> Void)?
    var onTapSound: (() -> Void)?
    /// Label of the key back to the letters.
    var backTitle = "あ" { didSet { backButton.setTitle(backTitle, for: .normal) } }

    private let collection: UICollectionView
    private let bottomBar = UIView()
    private let backButton = UIButton(type: .system)
    private let backspaceButton = UIButton(type: .system)
    private let catScroll = UIScrollView()
    private let catStack = UIStackView()
    private var catButtons: [UIButton] = []

    /// (tab icon, emoji list). Recents is prepended when non-empty.
    private var sections: [(icon: String, emojis: [String])] = []
    private var currentIndex = 0

    override init(frame: CGRect) {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumInteritemSpacing = 0
        layout.minimumLineSpacing = 2
        collection = UICollectionView(frame: .zero, collectionViewLayout: layout)
        super.init(frame: frame)
        backgroundColor = FlickPalette.background
        buildSections()
        setupCollection()
        setupBottomBar()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    private func buildSections() {
        var s: [(String, [String])] = []
        let recents = AppGroupStore.shared.emojiRecents
        if !recents.isEmpty { s.append(("🕘", recents)) }
        for c in Self.categories { s.append((c.icon, c.emojis)) }
        sections = s
        if currentIndex >= sections.count { currentIndex = 0 }
    }

    private func setupCollection() {
        collection.backgroundColor = .clear
        collection.dataSource = self
        collection.delegate = self
        collection.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "emoji")
        collection.alwaysBounceVertical = true
        collection.translatesAutoresizingMaskIntoConstraints = false
        addSubview(collection)
    }

    private func setupBottomBar() {
        bottomBar.backgroundColor = .clear
        bottomBar.translatesAutoresizingMaskIntoConstraints = false
        addSubview(bottomBar)

        backButton.setTitle(backTitle, for: .normal)
        backButton.setTitleColor(.label, for: .normal)
        backButton.titleLabel?.font = .systemFont(ofSize: 17)
        backButton.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        backButton.translatesAutoresizingMaskIntoConstraints = false
        bottomBar.addSubview(backButton)

        backspaceButton.setImage(UIImage(systemName: "delete.left"), for: .normal)
        backspaceButton.tintColor = .label
        backspaceButton.addTarget(self, action: #selector(backspaceTapped), for: .touchUpInside)
        backspaceButton.translatesAutoresizingMaskIntoConstraints = false
        bottomBar.addSubview(backspaceButton)

        catScroll.showsHorizontalScrollIndicator = false
        catScroll.translatesAutoresizingMaskIntoConstraints = false
        bottomBar.addSubview(catScroll)

        catStack.axis = .horizontal
        catStack.distribution = .fill
        catStack.translatesAutoresizingMaskIntoConstraints = false
        catScroll.addSubview(catStack)
        for (i, sec) in sections.enumerated() {
            let b = UIButton(type: .system)
            b.setTitle(sec.icon, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 18)
            b.widthAnchor.constraint(equalToConstant: 38).isActive = true
            b.tag = i
            b.addTarget(self, action: #selector(categoryTapped(_:)), for: .touchUpInside)
            catStack.addArrangedSubview(b)
            catButtons.append(b)
        }

        NSLayoutConstraint.activate([
            collection.topAnchor.constraint(equalTo: topAnchor),
            collection.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 3),
            collection.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -3),
            collection.bottomAnchor.constraint(equalTo: bottomBar.topAnchor),

            bottomBar.leadingAnchor.constraint(equalTo: leadingAnchor),
            bottomBar.trailingAnchor.constraint(equalTo: trailingAnchor),
            bottomBar.bottomAnchor.constraint(equalTo: bottomAnchor),
            bottomBar.heightAnchor.constraint(equalToConstant: 44),

            backButton.leadingAnchor.constraint(equalTo: bottomBar.leadingAnchor),
            backButton.centerYAnchor.constraint(equalTo: bottomBar.centerYAnchor),
            backButton.widthAnchor.constraint(equalToConstant: 46),
            backButton.heightAnchor.constraint(equalTo: bottomBar.heightAnchor),

            backspaceButton.trailingAnchor.constraint(equalTo: bottomBar.trailingAnchor),
            backspaceButton.centerYAnchor.constraint(equalTo: bottomBar.centerYAnchor),
            backspaceButton.widthAnchor.constraint(equalToConstant: 46),
            backspaceButton.heightAnchor.constraint(equalTo: bottomBar.heightAnchor),

            catScroll.leadingAnchor.constraint(equalTo: backButton.trailingAnchor),
            catScroll.trailingAnchor.constraint(equalTo: backspaceButton.leadingAnchor),
            catScroll.topAnchor.constraint(equalTo: bottomBar.topAnchor),
            catScroll.bottomAnchor.constraint(equalTo: bottomBar.bottomAnchor),

            catStack.topAnchor.constraint(equalTo: catScroll.topAnchor),
            catStack.bottomAnchor.constraint(equalTo: catScroll.bottomAnchor),
            catStack.leadingAnchor.constraint(equalTo: catScroll.leadingAnchor),
            catStack.trailingAnchor.constraint(equalTo: catScroll.trailingAnchor),
            catStack.heightAnchor.constraint(equalTo: catScroll.heightAnchor),
        ])
        highlightCategory()
    }

    private func highlightCategory() {
        for (i, b) in catButtons.enumerated() {
            b.backgroundColor = i == currentIndex ? FlickPalette.keyFill : .clear
            b.layer.cornerRadius = 6
        }
    }

    // MARK: Actions

    @objc private func backTapped() { onTapSound?(); onBack?() }
    @objc private func backspaceTapped() { onTapSound?(); onBackspace?() }

    @objc private func categoryTapped(_ sender: UIButton) {
        onTapSound?()
        currentIndex = sender.tag
        highlightCategory()
        collection.reloadData()
        if collection.numberOfItems(inSection: 0) > 0 {
            collection.scrollToItem(at: IndexPath(item: 0, section: 0), at: .top, animated: false)
        }
    }

    // MARK: Collection

    func collectionView(_ cv: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        sections.indices.contains(currentIndex) ? sections[currentIndex].emojis.count : 0
    }

    func collectionView(_ cv: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = cv.dequeueReusableCell(withReuseIdentifier: "emoji", for: indexPath)
        let tag = 77
        let label: UILabel
        if let l = cell.contentView.viewWithTag(tag) as? UILabel {
            label = l
        } else {
            label = UILabel(frame: cell.contentView.bounds)
            label.tag = tag
            label.textAlignment = .center
            label.font = .systemFont(ofSize: 30)
            label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            cell.contentView.addSubview(label)
        }
        label.text = sections[currentIndex].emojis[indexPath.item]
        return cell
    }

    func collectionView(_ cv: UICollectionView, layout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let cols: CGFloat = 8
        let w = floor(cv.bounds.width / cols)
        return CGSize(width: w, height: w)
    }

    func collectionView(_ cv: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        onTapSound?()
        onPick?(sections[currentIndex].emojis[indexPath.item])
    }

    // MARK: Curated emoji sets (valid on the shipped iOS range)

    static let categories: [(icon: String, emojis: [String])] = [
        ("😀", ["😀","😃","😄","😁","😆","😅","😂","🤣","🥲","😊","😇","🙂","🙃","😉","😌","😍","🥰","😘","😗","😙","😚","😋","😛","😝","😜","🤪","🤨","🧐","🤓","😎","🥸","🤩","🥳","😏","😒","😞","😔","😟","😕","🙁","☹️","😣","😖","😫","😩","🥺","😢","😭","😤","😠","😡","🤬","🤯","😳","🥵","🥶","😱","😨","😰","😥","😓","🤗","🤔","🤭","🤫","🤥","😶","😐","😑","😬","🙄","😯","😦","😧","😮","😲","🥱","😴","🤤","😪","😵","🤐","🥴","🤢","🤮","🤧","😷","🤒","🤕","🤑","🤠","😈","👿","👹","👺","🤡","💩","👻","💀","👽","👾","🤖","🎃","😺","😸","😹","😻","😼","😽","🙀","😿","😾","👋","🤚","🖐","✋","🖖","👌","🤌","🤏","✌️","🤞","🤟","🤘","🤙","👈","👉","👆","👇","☝️","👍","👎","✊","👊","🤛","🤜","👏","🙌","👐","🤲","🙏","💪","👀","👁️","👅","👄","💋","🧠","🫀","🦷","👶","🧒","👦","👧","🧑","👨","👩","🧓","👴","👵","🙆","🙅","💁","🙋","🙇","🤦","🤷"]),
        ("🐻", ["🐶","🐱","🐭","🐹","🐰","🦊","🐻","🐼","🐨","🐯","🦁","🐮","🐷","🐽","🐸","🐵","🙈","🙉","🙊","🐔","🐧","🐦","🐤","🐣","🐥","🦆","🦅","🦉","🦇","🐺","🐗","🐴","🦄","🐝","🐛","🦋","🐌","🐞","🐜","🦗","🕷️","🦂","🐢","🐍","🦎","🦖","🦕","🐙","🦑","🦐","🦞","🦀","🐡","🐠","🐟","🐬","🐳","🐋","🦈","🐊","🐅","🐆","🦓","🦍","🦧","🐘","🦛","🦏","🐪","🐫","🦒","🦘","🐃","🐂","🐄","🐎","🐖","🐏","🐑","🦙","🐐","🦌","🐕","🐩","🦮","🐈","🐓","🦃","🦚","🦜","🦢","🦩","🕊️","🐇","🦝","🦨","🦦","🦥","🐁","🐀","🐿️","🦔","🐉","🐲","🌵","🎄","🌲","🌳","🌴","🌱","🌿","☘️","🍀","🎍","🍃","🍂","🍁","🌾","🌺","🌸","🌼","🌻","🌷","🌹","🥀","🌽","🍄","🐚","🌊","💧","🔥","🌈","⭐️","🌟","✨","⚡️","☀️","🌤️","⛅️","☁️","🌧️","⛈️","❄️","☃️","⛄️","💨","🌪️","🌫️","🌙","🌝","🌚","🌕","🌑","🪐","🌎","🌍","🌏"]),
        ("🍎", ["🍏","🍎","🍐","🍊","🍋","🍌","🍉","🍇","🍓","🫐","🍈","🍒","🍑","🥭","🍍","🥥","🥝","🍅","🍆","🥑","🥦","🥬","🥒","🌶️","🫑","🌽","🥕","🧄","🧅","🥔","🍠","🥐","🥯","🍞","🥖","🥨","🧀","🥚","🍳","🧈","🥞","🧇","🥓","🥩","🍗","🍖","🌭","🍔","🍟","🍕","🥪","🥙","🧆","🌮","🌯","🥗","🥘","🍝","🍜","🍲","🍛","🍣","🍱","🥟","🍤","🍙","🍚","🍘","🍥","🥮","🍢","🍡","🍧","🍨","🍦","🥧","🧁","🍰","🎂","🍮","🍭","🍬","🍫","🍿","🍩","🍪","🌰","🥜","🍯","🥛","🍼","☕️","🍵","🧃","🥤","🧋","🍶","🍺","🍻","🥂","🍷","🥃","🍸","🍹","🧉","🍾","🥄","🍴","🍽️","🥣","🥡","🥢","🧂"]),
        ("⚽️", ["⚽️","🏀","🏈","⚾️","🥎","🎾","🏐","🏉","🥏","🎱","🪀","🏓","🏸","🏒","🏑","🥍","🏏","🥅","⛳️","🪁","🏹","🎣","🤿","🥊","🥋","🎽","🛹","🛼","🛷","⛸️","🥌","🎿","⛷️","🏂","🪂","🏋️","🤼","🤸","⛹️","🤺","🤾","🏌️","🏇","🧘","🏄","🏊","🤽","🚣","🧗","🚵","🚴","🏆","🥇","🥈","🥉","🏅","🎖️","🏵️","🎗️","🎫","🎟️","🎪","🤹","🎭","🩰","🎨","🎬","🎤","🎧","🎼","🎹","🥁","🪘","🎷","🎺","🪗","🎸","🪕","🎻","🎲","♟️","🎯","🎳","🎮","🎰","🧩"]),
        ("🚗", ["🚗","🚕","🚙","🚌","🚎","🏎️","🚓","🚑","🚒","🚐","🛻","🚚","🚛","🚜","🦯","🦽","🦼","🛴","🚲","🛵","🏍️","🛺","🚨","🚔","🚍","🚘","🚖","🚡","🚠","🚟","🚃","🚋","🚝","🚄","🚅","🚈","🚂","🚆","🚇","🚊","🚉","✈️","🛫","🛬","🛩️","💺","🛰️","🚀","🛸","🚁","🛶","⛵️","🚤","🛥️","🛳️","⛴️","🚢","⚓️","⛽️","🚧","🚦","🚥","🗺️","🗿","🗽","🗼","🏰","🏯","🏟️","🎡","🎢","🎠","⛲️","⛱️","🏖️","🏝️","🏜️","🌋","⛰️","🏔️","🗻","🏕️","⛺️","🏠","🏡","🏘️","🏚️","🏗️","🏢","🏬","🏣","🏤","🏥","🏦","🏨","🏪","🏫","🏩","💒","🏛️","⛪️","🕌","🕍","🛕","🕋","⛩️","🛤️","🌁","🌃","🏙️","🌄","🌅","🌆","🌇","🌉","🎑","🌌"]),
        ("💡", ["⌚️","📱","📲","💻","⌨️","🖥️","🖨️","🖱️","🕹️","💽","💾","💿","📀","📼","📷","📸","📹","🎥","📞","☎️","📟","📠","📺","📻","🎙️","⏱️","⏲️","⏰","🕰️","⌛️","⏳","📡","🔋","🔌","💡","🔦","🕯️","🧯","🛢️","💸","💵","💴","💶","💷","💰","💳","💎","⚖️","🧰","🔧","🔨","⚒️","🛠️","⛏️","🔩","⚙️","🧱","⛓️","🧲","🔫","💣","🧨","🔪","🗡️","⚔️","🛡️","🚬","⚰️","⚱️","🏺","🔮","📿","🧿","💈","⚗️","🔭","🔬","🕳️","💊","💉","🩸","🧬","🦠","🧫","🧪","🌡️","🧹","🧺","🧻","🚽","🚰","🚿","🛁","🛀","🧼","🪒","🧽","🧴","🛎️","🔑","🗝️","🚪","🛋️","🛏️","🛌","🧸","🖼️","🛍️","🛒","🎁","🎈","🎏","🎀","🎊","🎉","🧧","✉️","📩","📨","📧","💌","📦","📫","📮","📝","✏️","📚","📖","🔖","🔗","📎","📐","📏","📌","📍","✂️","🖊️","🖌️","🔍","🔎","🔒","🔓","🔑"]),
        ("❤️", ["❤️","🧡","💛","💚","💙","💜","🖤","🤍","🤎","💔","❣️","💕","💞","💓","💗","💖","💘","💝","💟","☮️","✝️","☪️","🕉️","☸️","✡️","🔯","🕎","☯️","☦️","🛐","⛎","♈️","♉️","♊️","♋️","♌️","♍️","♎️","♏️","♐️","♑️","♒️","♓️","🆔","⚛️","🉑","☢️","☣️","📴","📳","🈶","🈚️","🈸","🈺","🈷️","✴️","🆚","💮","🉐","㊙️","㊗️","🈴","🈵","🈹","🈲","🅰️","🅱️","🆎","🆑","🅾️","🆘","❌","⭕️","🛑","⛔️","📛","🚫","💯","💢","♨️","🚷","🚯","🚳","🚱","🔞","📵","🚭","❗️","❓","❕","❔","‼️","⁉️","🔅","🔆","〽️","⚠️","🚸","🔱","⚜️","🔰","♻️","✅","🈯️","💹","❇️","✳️","❎","🌐","💠","Ⓜ️","🌀","💤","🏧","🚾","♿️","🅿️","🈳","🈂️","🛂","🛃","🛄","🛅","🚹","🚺","🚼","🚻","🚮","🎦","📶","🈁","🔣","ℹ️","🔤","🔡","🔠","🆖","🆗","🆙","🆒","🆕","🆓","🔟","🔢","▶️","⏸️","⏯️","⏹️","⏺️","⏭️","⏮️","⏩️","⏪️","🔼","🔽","➡️","⬅️","⬆️","⬇️","↗️","↘️","↙️","↖️","↕️","↔️","↪️","↩️","🔀","🔁","🔂","🔄","🎵","🎶","➕","➖","➗","✖️","♾️","💲","💱","™️","©️","®️","✔️","☑️","🔘","🔴","🟠","🟡","🟢","🔵","🟣","⚫️","⚪️","🟤","🔺","🔻","🔸","🔹","🔶","🔷","🔳","🔲","⬛️","⬜️","🟥","🟧","🟨","🟩","🟦","🟪","🟫","🔔","🔕"]),
        ("🚩", ["🏳️","🏴","🏁","🚩","🏳️‍🌈","🏴‍☠️","🇯🇵","🇻🇳","🇺🇸","🇬🇧","🇰🇷","🇨🇳","🇫🇷","🇩🇪","🇪🇸","🇮🇹","🇷🇺","🇧🇷","🇮🇩","🇹🇭","🇮🇳","🇨🇦","🇦🇺","🇸🇬","🇲🇾","🇵🇭","🇳🇱","🇸🇪","🇨🇭","🇹🇷","🇸🇦","🇦🇪","🇭🇰","🇹🇼","🇲🇽","🇦🇷","🇵🇹","🇵🇱","🇺🇦","🇳🇿"]),
    ]
}

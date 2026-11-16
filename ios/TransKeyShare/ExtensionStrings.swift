import Foundation

// Shared by the keyboard and share extension targets. Foundation only, so
// test/native/ios_extension_logic_test.swift can compile it on a Mac.

/// In-app-language localization for the keyboard and share extensions. They must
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
        return table[l]?[key] ?? extra[l]?[key] ?? shared[l]?[key]
            ?? table["en"]?[key] ?? extra["en"]?[key] ?? shared["en"]?[key] ?? key
    }

    /// Every "lang/key" an English entry has and that locale lacks. Empty
    /// when the tables are complete; read by the native logic test.
    static func coverageGaps() -> [String] {
        var gaps: [String] = []
        for source in [table, extra, shared] {
            let keys = (source["en"] ?? [:]).keys
            for (lang, entries) in source {
                for key in keys where (entries[key] ?? "").isEmpty { gaps.append("\(lang)/\(key)") }
            }
            if source.count != 14 { gaps.append("locales=\(source.count)") }
        }
        return gaps.sorted()
    }

    /// Strings the share extension needs, plus the per-feature daily
    /// allowance messages. `{n}` is the number of free uses per day.
    private static let shared: [String: [String: String]] = [
        "en": [
            "summarize": "Summarize",
            "explain": "Explain",
            "readingImage": "Reading the text in the image...",
            "sourceText": "Source text",
            "noTextFound": "No text found",
            "couldNotReadText": "Could not read the text",
            "couldNotReadImage": "Could not read the image",
            "noTextInImage": "No text found in the image",
            "linkHint": "This is a link. Open the page, select the text you want, and share that text to TransKey.",
            "errDailyLimitReply": "You have used all {n} free replies for today. Come back tomorrow or upgrade for unlimited use.",
            "errDailyLimitRefine": "You have used all {n} free refines for today. Come back tomorrow or upgrade for unlimited use.",
            "errDailyLimitSummarize": "You have used all {n} free summaries for today. Come back tomorrow or upgrade for unlimited use.",
            "errDailyLimitExplain": "You have used all {n} free explanations for today. Come back tomorrow or upgrade for unlimited use.",
        ],
        "vi": [
            "summarize": "Tóm tắt",
            "explain": "Giải thích",
            "readingImage": "Đang đọc chữ trong ảnh...",
            "sourceText": "Nội dung gốc",
            "noTextFound": "Không tìm thấy chữ nào",
            "couldNotReadText": "Không đọc được nội dung",
            "couldNotReadImage": "Không đọc được ảnh",
            "noTextInImage": "Không tìm thấy chữ nào trong ảnh",
            "linkHint": "Đây là một đường liên kết. Hãy mở trang, chọn đoạn chữ bạn cần rồi chia sẻ đoạn chữ đó tới TransKey.",
            "errDailyLimitReply": "Bạn đã dùng hết {n} lượt trả lời miễn phí hôm nay. Hãy quay lại vào ngày mai hoặc nâng cấp để dùng không giới hạn.",
            "errDailyLimitRefine": "Bạn đã dùng hết {n} lượt trau chuốt miễn phí hôm nay. Hãy quay lại vào ngày mai hoặc nâng cấp để dùng không giới hạn.",
            "errDailyLimitSummarize": "Bạn đã dùng hết {n} lượt tóm tắt miễn phí hôm nay. Hãy quay lại vào ngày mai hoặc nâng cấp để dùng không giới hạn.",
            "errDailyLimitExplain": "Bạn đã dùng hết {n} lượt giải thích miễn phí hôm nay. Hãy quay lại vào ngày mai hoặc nâng cấp để dùng không giới hạn.",
        ],
        "ar": [
            "summarize": "تلخيص",
            "explain": "شرح",
            "readingImage": "جارٍ قراءة النص في الصورة...",
            "sourceText": "النص الأصلي",
            "noTextFound": "لم يتم العثور على نص",
            "couldNotReadText": "تعذّرت قراءة النص",
            "couldNotReadImage": "تعذّرت قراءة الصورة",
            "noTextInImage": "لم يتم العثور على نص في الصورة",
            "linkHint": "هذا رابط. افتح الصفحة وحدد النص الذي تريده ثم شاركه مع TransKey.",
            "errDailyLimitReply": "لقد استخدمت جميع الردود المجانية لهذا اليوم ({n}). عد غدًا أو قم بالترقية للاستخدام غير المحدود.",
            "errDailyLimitRefine": "لقد استخدمت جميع مرات تحسين الصياغة المجانية لهذا اليوم ({n}). عد غدًا أو قم بالترقية للاستخدام غير المحدود.",
            "errDailyLimitSummarize": "لقد استخدمت جميع الملخصات المجانية لهذا اليوم ({n}). عد غدًا أو قم بالترقية للاستخدام غير المحدود.",
            "errDailyLimitExplain": "لقد استخدمت جميع الشروحات المجانية لهذا اليوم ({n}). عد غدًا أو قم بالترقية للاستخدام غير المحدود.",
        ],
        "de": [
            "summarize": "Zusammenfassen",
            "explain": "Erklären",
            "readingImage": "Text im Bild wird gelesen...",
            "sourceText": "Ausgangstext",
            "noTextFound": "Kein Text gefunden",
            "couldNotReadText": "Der Text konnte nicht gelesen werden",
            "couldNotReadImage": "Das Bild konnte nicht gelesen werden",
            "noTextInImage": "Kein Text im Bild gefunden",
            "linkHint": "Das ist ein Link. Öffne die Seite, markiere den gewünschten Text und teile diesen Text mit TransKey.",
            "errDailyLimitReply": "Du hast heute alle {n} kostenlosen Antworten verbraucht. Komm morgen wieder oder upgrade für unbegrenzte Nutzung.",
            "errDailyLimitRefine": "Du hast heute alle {n} kostenlosen Verbesserungen verbraucht. Komm morgen wieder oder upgrade für unbegrenzte Nutzung.",
            "errDailyLimitSummarize": "Du hast heute alle {n} kostenlosen Zusammenfassungen verbraucht. Komm morgen wieder oder upgrade für unbegrenzte Nutzung.",
            "errDailyLimitExplain": "Du hast heute alle {n} kostenlosen Erklärungen verbraucht. Komm morgen wieder oder upgrade für unbegrenzte Nutzung.",
        ],
        "es": [
            "summarize": "Resumir",
            "explain": "Explicar",
            "readingImage": "Leyendo el texto de la imagen...",
            "sourceText": "Texto original",
            "noTextFound": "No se encontró texto",
            "couldNotReadText": "No se pudo leer el texto",
            "couldNotReadImage": "No se pudo leer la imagen",
            "noTextInImage": "No se encontró texto en la imagen",
            "linkHint": "Esto es un enlace. Abre la página, selecciona el texto que quieras y comparte ese texto con TransKey.",
            "errDailyLimitReply": "Has usado las {n} respuestas gratuitas de hoy. Vuelve mañana o mejora tu plan para un uso ilimitado.",
            "errDailyLimitRefine": "Has usado las {n} mejoras de texto gratuitas de hoy. Vuelve mañana o mejora tu plan para un uso ilimitado.",
            "errDailyLimitSummarize": "Has usado los {n} resúmenes gratuitos de hoy. Vuelve mañana o mejora tu plan para un uso ilimitado.",
            "errDailyLimitExplain": "Has usado las {n} explicaciones gratuitas de hoy. Vuelve mañana o mejora tu plan para un uso ilimitado.",
        ],
        "fr": [
            "summarize": "Résumer",
            "explain": "Expliquer",
            "readingImage": "Lecture du texte de l'image...",
            "sourceText": "Texte d'origine",
            "noTextFound": "Aucun texte trouvé",
            "couldNotReadText": "Impossible de lire le texte",
            "couldNotReadImage": "Impossible de lire l'image",
            "noTextInImage": "Aucun texte trouvé dans l'image",
            "linkHint": "Ceci est un lien. Ouvrez la page, sélectionnez le texte voulu, puis partagez ce texte avec TransKey.",
            "errDailyLimitReply": "Vous avez utilisé vos {n} réponses gratuites du jour. Revenez demain ou passez à l'illimité.",
            "errDailyLimitRefine": "Vous avez utilisé vos {n} reformulations gratuites du jour. Revenez demain ou passez à l'illimité.",
            "errDailyLimitSummarize": "Vous avez utilisé vos {n} résumés gratuits du jour. Revenez demain ou passez à l'illimité.",
            "errDailyLimitExplain": "Vous avez utilisé vos {n} explications gratuites du jour. Revenez demain ou passez à l'illimité.",
        ],
        "id": [
            "summarize": "Ringkas",
            "explain": "Jelaskan",
            "readingImage": "Membaca teks di gambar...",
            "sourceText": "Teks asli",
            "noTextFound": "Teks tidak ditemukan",
            "couldNotReadText": "Teks tidak dapat dibaca",
            "couldNotReadImage": "Gambar tidak dapat dibaca",
            "noTextInImage": "Tidak ada teks di gambar",
            "linkHint": "Ini adalah tautan. Buka halamannya, pilih teks yang kamu inginkan, lalu bagikan teks itu ke TransKey.",
            "errDailyLimitReply": "Kamu sudah memakai {n} balasan gratis hari ini. Kembali lagi besok atau upgrade untuk pemakaian tanpa batas.",
            "errDailyLimitRefine": "Kamu sudah memakai {n} perbaikan tulisan gratis hari ini. Kembali lagi besok atau upgrade untuk pemakaian tanpa batas.",
            "errDailyLimitSummarize": "Kamu sudah memakai {n} ringkasan gratis hari ini. Kembali lagi besok atau upgrade untuk pemakaian tanpa batas.",
            "errDailyLimitExplain": "Kamu sudah memakai {n} penjelasan gratis hari ini. Kembali lagi besok atau upgrade untuk pemakaian tanpa batas.",
        ],
        "it": [
            "summarize": "Riassumi",
            "explain": "Spiega",
            "readingImage": "Lettura del testo nell'immagine...",
            "sourceText": "Testo originale",
            "noTextFound": "Nessun testo trovato",
            "couldNotReadText": "Impossibile leggere il testo",
            "couldNotReadImage": "Impossibile leggere l'immagine",
            "noTextInImage": "Nessun testo trovato nell'immagine",
            "linkHint": "Questo è un link. Apri la pagina, seleziona il testo che ti serve e condividi quel testo con TransKey.",
            "errDailyLimitReply": "Hai usato tutte le {n} risposte gratuite di oggi. Torna domani o passa all'uso illimitato.",
            "errDailyLimitRefine": "Hai usato tutte le {n} riformulazioni gratuite di oggi. Torna domani o passa all'uso illimitato.",
            "errDailyLimitSummarize": "Hai usato tutti i {n} riassunti gratuiti di oggi. Torna domani o passa all'uso illimitato.",
            "errDailyLimitExplain": "Hai usato tutte le {n} spiegazioni gratuite di oggi. Torna domani o passa all'uso illimitato.",
        ],
        "ja": [
            "summarize": "要約",
            "explain": "解説",
            "readingImage": "画像内のテキストを読み取り中...",
            "sourceText": "元のテキスト",
            "noTextFound": "テキストが見つかりません",
            "couldNotReadText": "テキストを読み取れませんでした",
            "couldNotReadImage": "画像を読み取れませんでした",
            "noTextInImage": "画像内にテキストが見つかりません",
            "linkHint": "これはリンクです。ページを開いて必要なテキストを選択し、そのテキストをTransKeyに共有してください。",
            "errDailyLimitReply": "本日の無料の返信（{n}回）を使い切りました。明日またお試しいただくか、アップグレードで無制限にご利用ください。",
            "errDailyLimitRefine": "本日の無料の文章の磨き上げ（{n}回）を使い切りました。明日またお試しいただくか、アップグレードで無制限にご利用ください。",
            "errDailyLimitSummarize": "本日の無料の要約（{n}回）を使い切りました。明日またお試しいただくか、アップグレードで無制限にご利用ください。",
            "errDailyLimitExplain": "本日の無料の解説（{n}回）を使い切りました。明日またお試しいただくか、アップグレードで無制限にご利用ください。",
        ],
        "ko": [
            "summarize": "요약",
            "explain": "설명",
            "readingImage": "이미지의 텍스트를 읽는 중...",
            "sourceText": "원문",
            "noTextFound": "텍스트를 찾을 수 없습니다",
            "couldNotReadText": "텍스트를 읽을 수 없습니다",
            "couldNotReadImage": "이미지를 읽을 수 없습니다",
            "noTextInImage": "이미지에서 텍스트를 찾을 수 없습니다",
            "linkHint": "링크입니다. 페이지를 열고 원하는 텍스트를 선택한 뒤 그 텍스트를 TransKey로 공유하세요.",
            "errDailyLimitReply": "오늘의 무료 답장 {n}회를 모두 사용했습니다. 내일 다시 이용하거나 업그레이드해 무제한으로 사용하세요.",
            "errDailyLimitRefine": "오늘의 무료 문장 다듬기 {n}회를 모두 사용했습니다. 내일 다시 이용하거나 업그레이드해 무제한으로 사용하세요.",
            "errDailyLimitSummarize": "오늘의 무료 요약 {n}회를 모두 사용했습니다. 내일 다시 이용하거나 업그레이드해 무제한으로 사용하세요.",
            "errDailyLimitExplain": "오늘의 무료 설명 {n}회를 모두 사용했습니다. 내일 다시 이용하거나 업그레이드해 무제한으로 사용하세요.",
        ],
        "pt": [
            "summarize": "Resumir",
            "explain": "Explicar",
            "readingImage": "Lendo o texto da imagem...",
            "sourceText": "Texto original",
            "noTextFound": "Nenhum texto encontrado",
            "couldNotReadText": "Não foi possível ler o texto",
            "couldNotReadImage": "Não foi possível ler a imagem",
            "noTextInImage": "Nenhum texto encontrado na imagem",
            "linkHint": "Isto é um link. Abra a página, selecione o texto que você quer e compartilhe esse texto com o TransKey.",
            "errDailyLimitReply": "Você usou as {n} respostas gratuitas de hoje. Volte amanhã ou faça upgrade para uso ilimitado.",
            "errDailyLimitRefine": "Você usou as {n} melhorias de texto gratuitas de hoje. Volte amanhã ou faça upgrade para uso ilimitado.",
            "errDailyLimitSummarize": "Você usou os {n} resumos gratuitos de hoje. Volte amanhã ou faça upgrade para uso ilimitado.",
            "errDailyLimitExplain": "Você usou as {n} explicações gratuitas de hoje. Volte amanhã ou faça upgrade para uso ilimitado.",
        ],
        "ru": [
            "summarize": "Пересказать",
            "explain": "Объяснить",
            "readingImage": "Чтение текста на изображении...",
            "sourceText": "Исходный текст",
            "noTextFound": "Текст не найден",
            "couldNotReadText": "Не удалось прочитать текст",
            "couldNotReadImage": "Не удалось прочитать изображение",
            "noTextInImage": "На изображении нет текста",
            "linkHint": "Это ссылка. Откройте страницу, выделите нужный текст и поделитесь этим текстом с TransKey.",
            "errDailyLimitReply": "Вы использовали все бесплатные ответы на сегодня ({n}). Возвращайтесь завтра или перейдите на безлимит.",
            "errDailyLimitRefine": "Вы использовали все бесплатные улучшения текста на сегодня ({n}). Возвращайтесь завтра или перейдите на безлимит.",
            "errDailyLimitSummarize": "Вы использовали все бесплатные пересказы на сегодня ({n}). Возвращайтесь завтра или перейдите на безлимит.",
            "errDailyLimitExplain": "Вы использовали все бесплатные объяснения на сегодня ({n}). Возвращайтесь завтра или перейдите на безлимит.",
        ],
        "th": [
            "summarize": "สรุป",
            "explain": "อธิบาย",
            "readingImage": "กำลังอ่านข้อความในรูปภาพ...",
            "sourceText": "ข้อความต้นฉบับ",
            "noTextFound": "ไม่พบข้อความ",
            "couldNotReadText": "อ่านข้อความไม่ได้",
            "couldNotReadImage": "อ่านรูปภาพไม่ได้",
            "noTextInImage": "ไม่พบข้อความในรูปภาพ",
            "linkHint": "นี่คือลิงก์ เปิดหน้านั้น เลือกข้อความที่ต้องการ แล้วแชร์ข้อความนั้นมาที่ TransKey",
            "errDailyLimitReply": "คุณใช้การตอบกลับฟรีของวันนี้ครบ {n} ครั้งแล้ว กลับมาใหม่พรุ่งนี้หรืออัปเกรดเพื่อใช้งานไม่จำกัด",
            "errDailyLimitRefine": "คุณใช้การเกลาข้อความฟรีของวันนี้ครบ {n} ครั้งแล้ว กลับมาใหม่พรุ่งนี้หรืออัปเกรดเพื่อใช้งานไม่จำกัด",
            "errDailyLimitSummarize": "คุณใช้การสรุปฟรีของวันนี้ครบ {n} ครั้งแล้ว กลับมาใหม่พรุ่งนี้หรืออัปเกรดเพื่อใช้งานไม่จำกัด",
            "errDailyLimitExplain": "คุณใช้การอธิบายฟรีของวันนี้ครบ {n} ครั้งแล้ว กลับมาใหม่พรุ่งนี้หรืออัปเกรดเพื่อใช้งานไม่จำกัด",
        ],
        "zh": [
            "summarize": "摘要",
            "explain": "解释",
            "readingImage": "正在读取图片中的文字...",
            "sourceText": "原文",
            "noTextFound": "未找到文字",
            "couldNotReadText": "无法读取文字",
            "couldNotReadImage": "无法读取图片",
            "noTextInImage": "图片中未找到文字",
            "linkHint": "这是一个链接。请打开页面，选中需要的文字，再将该文字分享到 TransKey。",
            "errDailyLimitReply": "今天的 {n} 次免费回复已用完。请明天再来，或升级以无限使用。",
            "errDailyLimitRefine": "今天的 {n} 次免费润色已用完。请明天再来，或升级以无限使用。",
            "errDailyLimitSummarize": "今天的 {n} 次免费摘要已用完。请明天再来，或升级以无限使用。",
            "errDailyLimitExplain": "今天的 {n} 次免费解释已用完。请明天再来，或升级以无限使用。",
        ],
    ]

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

extension APIError {
    /// What the user reads for this error, in the app's UI language. A used-up
    /// per-feature allowance names the feature and the number; every other
    /// case uses its fixed string.
    var localizedMessage: String {
        if case .featureDailyLimit(_, let limit) = self {
            return KB.t(messageKey).replacingOccurrences(of: "{n}", with: String(limit))
        }
        return KB.t(messageKey)
    }
}

extension Error {
    /// `localizedMessage` for an `APIError`, the system text for anything else.
    var extensionMessage: String {
        (self as? APIError)?.localizedMessage ?? localizedDescription
    }
}

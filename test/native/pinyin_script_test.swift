import Foundation

@main
struct PinyinScriptTest {
    static func main() {
        let simplified = PinyinHanziConverter()
        let traditional = PinyinHanziConverter(traditional: true)
        let cases = [
            ("tushuguan", "图书馆", "圖書館"),
            ("xuexi", "学习", "學習"),
            ("hanyu", "汉语", "漢語"),
            ("zhongguo", "中国", "中國"),
            ("dianhua", "电话", "電話"),
            ("diannao", "电脑", "電腦"),
            ("huoche", "火车", "火車"),
            ("toufa", "头发", "頭髮"),
            ("fazhan", "发展", "發展"),
            ("houmian", "后面", "後面"),
            ("huanghou", "皇后", "皇后"),
            ("shijie", "世界", "世界"),
            ("nihao", "你好", "你好"),
            ("women", "我们", "我們"),
        ]
        var assertions = 0
        func check(_ condition: Bool, _ message: String) {
            precondition(condition, message)
            assertions += 1
        }
        check(simplified.convert("").isEmpty, "Empty Simplified input")
        check(traditional.convert("").isEmpty, "Empty Traditional input")
        for (reading, simp, trad) in cases {
            let a = simplified.convert(reading)
            let b = traditional.convert(reading)
            check(a.first == simp, "Simplified \(reading): \(a)")
            check(b.first == trad, "Traditional \(reading): \(b)")
            check(Set(a).count == a.count && Set(b).count == b.count, "Duplicate candidates")
            if simp != trad {
                check(!b.contains(simp), "Simplified candidate leaked into Traditional \(reading)")
            }
            // A shorter query and a different script must not poison a later lookup.
            _ = traditional.convert(String(reading.dropLast()))
            check(simplified.convert(reading).first == simp, "Simplified after switching")
            check(traditional.convert(reading).first == trad, "Traditional after deletion")
        }
        check(traditional.convert("tushug").contains("圖書館"), "Traditional predictive prefix")
        check(simplified.convert("tushug").contains("图书馆"), "Simplified predictive prefix")
        check(traditional.convert("tushuguanzhongguo").contains("圖書館中國"), "Traditional segmentation")
        check(simplified.convert("tushuguanzhongguo").contains("图书馆中国"), "Simplified segmentation")
        check(traditional.convert("xqz").isEmpty, "Unknown Pinyin remains raw")
        check(simplified.isReady && traditional.isReady, "Both real databases loaded")
        print("PINYIN_SCRIPT_ASSERTIONS=\(assertions) PASSED")
    }
}

import Foundation
import NaturalLanguage
import Translation

func has(_ s:String,_ pattern:String) -> Bool { s.range(of:pattern,options:.regularExpression) != nil }
func han(_ s:String)->Bool { has(s,"[一-鿿]") }
func kana(_ s:String)->Bool { has(s,"[ぁ-ヿ]") }
func hangul(_ s:String)->Bool { has(s,"[가-힣]") }
func language(_ s:String)->String {
    if kana(s) { return "ja" }
    if hangul(s) { return "ko" }
    if han(s) { return "zh-Hans" }
    let id = NLLanguageRecognizer.dominantLanguage(for:s)?.rawValue ?? "en"
    if has(s,"^[ -~’‘…—–“”]+$") && s.split(separator:" ").count < 5 { return "en" }
    return id
}
struct Content {
    var original:String
    var pronunciation = ""
    var translation = ""
    var translations = [String:String]()
    var lang:String
    init(_ input:String) {
        let parts = input.components(separatedBy:.newlines).map{$0.trimmingCharacters(in:.whitespaces)}.filter{!$0.isEmpty}
        let base = parts.first(where:{kana($0) || hangul($0)}) ?? parts.first(where:{!$0.hasPrefix("/") && !has($0,"[əɪʊʃθðŋɹɑˈˌɛæɔʒʌ]")}) ?? parts.first ?? ""
        original = base
        lang = language(base)
        if lang.hasPrefix("zh") { return }
        for p in parts where p != base {
            if han(p) && !kana(p) && !hangul(p) && lang != "zh-Hans" && translation.isEmpty {
                translation = p
            } else if pronunciation.isEmpty && (has(p,"[əɪʊʃθðŋɹɑˈˌɛæɔʒʌ]") || p.hasPrefix("/") ||
                (["ja","ko","zh-Hans"].contains(lang) && has(p,"[a-zA-Z]") && !han(p) && !kana(p) && !hangul(p) && (NLLanguageRecognizer.dominantLanguage(for:p) != .english || has(p,"[āīūēōáíúéóǎǐǔěǒàìùèòü]")))) {
                pronunciation = p
            } else if let code = NLLanguageRecognizer.dominantLanguage(for:p)?.rawValue, code != lang && code != "und" {
                translations[code] = p
            }
        }
    }
}
final class Phonetics {
    static let shared = Phonetics()
    let sounds = ["AA":"ɑ","AE":"æ","AH":"ʌ","AO":"ɔ","AW":"aʊ","AY":"aɪ","B":"b","CH":"tʃ","D":"d","DH":"ð","EH":"ɛ","ER":"ɝ","EY":"eɪ","F":"f","G":"ɡ","HH":"h","IH":"ɪ","IY":"i","JH":"dʒ","K":"k","L":"l","M":"m","N":"n","NG":"ŋ","OW":"oʊ","OY":"ɔɪ","P":"p","R":"ɹ","S":"s","SH":"ʃ","T":"t","TH":"θ","UH":"ʊ","UW":"u","V":"v","W":"w","Y":"j","Z":"z","ZH":"ʒ"]
    private var lex = [Substring:Substring]()
    private init(){
        if let u = Bundle.main.url(forResource:"cmudict",withExtension:"dict"), let raw = try? String(contentsOf:u,encoding:.utf8) {
            for row in raw.split(separator:"\n") {
                guard let space = row.firstIndex(of:" ") else { continue }
                lex[row[..<space]] = row[row.index(after:space)...]
            }
        }
    }
    func ipa(_ word:Substring)->String {
        guard let entry = lex[word] ?? (word.hasSuffix("in'") ? lex[Substring(word.dropLast()+"g")] : nil) else { return String(word) }
        let tokens = entry.prefix(while:{$0 != "#"}).split(separator:" ")
        let multi = tokens.filter{$0.last?.isNumber == true}.count > 1
        var out = "", onset = ""
        for t in tokens {
            if let stress = t.last, stress.isNumber {
                if multi && stress != "0" { out += stress == "1" ? "ˈ" : "ˌ" }
                out += onset + (t == "AH0" ? "ə" : t == "ER0" ? "ɚ" : sounds[String(t.dropLast())] ?? "")
                onset = ""
            } else { onset += sounds[String(t)] ?? "" }
        }
        return out + onset
    }
    func readout(_ c:Content)->String {
        if c.lang.hasPrefix("zh") { return "" }
        if !c.pronunciation.isEmpty { return c.pronunciation }
        let s = c.original
        if c.lang == "en" {
            let words = s.lowercased().replacingOccurrences(of:"’",with:"'").split(whereSeparator:{!$0.isLetter && !$0.isNumber && $0 != "'"})
            return "/" + words.map(ipa).joined(separator:" ") + "/"
        }
        if c.lang == "ja", let tok = CFStringTokenizerCreate(nil,s as CFString,CFRangeMake(0,(s as NSString).length),kCFStringTokenizerUnitWord,Locale(identifier:"ja") as CFLocale) {
            var pieces = [String]()
            while CFStringTokenizerAdvanceToNextToken(tok).rawValue != 0 {
                let range = CFStringTokenizerGetCurrentTokenRange(tok)
                let text = (s as NSString).substring(with:NSRange(location:range.location,length:range.length))
                let latin = CFStringTokenizerCopyCurrentTokenAttribute(tok,kCFStringTokenizerAttributeLatinTranscription) as? String
                pieces.append(["は":"wa","へ":"e","を":"o"][text] ?? latin ?? text)
            }
            if !pieces.isEmpty { return pieces.joined(separator:" ") }
        }
        return s.applyingTransform(.toLatin,reverse:false) ?? s
    }
}
let choices = [("zh-Hans","简体中文"),("zh-Hant","繁體中文"),("en","英语"),("ja","日语"),("ko","韩语"),("fr","法语"),("de","德语"),("es","西班牙语"),("it","意大利语"),("pt","葡萄牙语"),("ru","俄语"),("th","泰语"),("vi","越南语"),("ar","阿拉伯语"),("id","印度尼西亚语"),("nl","荷兰语"),("off","不显示译文")]
func official(_ c:Content,_ target:String)->String {
    guard !c.lang.hasPrefix("zh"), target != "off", c.lang != target else { return "" }
    if target.hasPrefix("zh") {
        let value = c.translation
        let result = value.applyingTransform(StringTransform(target == "zh-Hans" ? "Traditional-Simplified" : "Simplified-Traditional"),reverse:false) ?? value
        return result == c.original ? "" : result
    }
    return c.translations[target] ?? ""
}
actor Translator {
    static let shared = Translator()
    var sessions = [String:TranslationSession]()
    func translate(_ c:Content,_ target:String = "zh-Hans") async -> String {
        guard !c.lang.hasPrefix("zh"), target != "off", c.lang != target else { return "" }
        let given = official(c,target)
        if !given.isEmpty { return given }
        let src = Locale.Language(identifier:c.lang), dst = Locale.Language(identifier:target)
        let key = c.lang + ":" + target
        if sessions[key] == nil {
            guard await LanguageAvailability().status(from:src,to:dst) == .installed else { return "" }
            if sessions.count >= 4 { sessions.removeAll() }
            sessions[key] = TranslationSession(installedSource:src,target:dst)
        }
        do { return try await sessions[key]!.translate(c.original).targetText }
        catch { sessions[key] = nil; return "" }
    }
}

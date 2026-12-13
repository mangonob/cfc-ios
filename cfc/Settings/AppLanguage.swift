import Foundation

enum AppLanguage: String, CaseIterable {
    case system
    case english = "en"
    case simplifiedChinese = "zh-Hans"
    case russian = "ru"
    case german = "de"
    case french = "fr"
    case japanese = "ja"
    case brazilianPortuguese = "pt-BR"
    case traditionalChinese = "zh-Hant"
    case polish = "pl"
    case korean = "ko"
    case spanish = "es-ES"
    case turkish = "tr"
    case latinAmericanSpanish = "es-419"
    case ukrainian = "uk"
    case italian = "it"
    case czech = "cs"
    case thai = "th"
    case danish = "da"
    case swedish = "sv"
    case dutch = "nl"
    case hungarian = "hu"
    case portuguese = "pt-PT"
    case vietnamese = "vi"
    case indonesian = "id"
    case finnish = "fi"
    case romanian = "ro"
    case greek = "el"
    case arabic = "ar"

    // 固定使用语言自称，切换语言后仍能找到原来的选项。
    var nativeName: String? {
        switch self {
        case .system: nil
        case .english: "English"
        case .simplifiedChinese: "简体中文"
        case .russian: "Русский"
        case .german: "Deutsch"
        case .french: "Français"
        case .japanese: "日本語"
        case .brazilianPortuguese: "Português (Brasil)"
        case .traditionalChinese: "繁體中文"
        case .polish: "Polski"
        case .korean: "한국어"
        case .spanish: "Español (España)"
        case .turkish: "Türkçe"
        case .latinAmericanSpanish: "Español (Latinoamérica)"
        case .ukrainian: "Українська"
        case .italian: "Italiano"
        case .czech: "Čeština"
        case .thai: "ไทย"
        case .danish: "Dansk"
        case .swedish: "Svenska"
        case .dutch: "Nederlands"
        case .hungarian: "Magyar"
        case .portuguese: "Português (Portugal)"
        case .vietnamese: "Tiếng Việt"
        case .indonesian: "Bahasa Indonesia"
        case .finnish: "Suomi"
        case .romanian: "Română"
        case .greek: "Ελληνικά"
        case .arabic: "العربية"
        }
    }

    func locale(system: Locale) -> Locale {
        self == .system ? system : Locale(identifier: rawValue)
    }
}

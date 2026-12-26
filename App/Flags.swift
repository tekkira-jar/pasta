import Foundation

// Флаг страны по имени сервера: сначала сам эмодзи-флаг в названии,
// затем известные коды/названия стран, иначе нейтральный глобус.
enum FlagBook {
    static func flag(forName name: String) -> String {
        let scalars = Array(name.unicodeScalars)
        guard scalars.count >= 2 else { return "🌐" }
        for i in 0..<(scalars.count - 1) {
            let a = scalars[i].value, b = scalars[i + 1].value
            if (0x1F1E6...0x1F1FF).contains(a), (0x1F1E6...0x1F1FF).contains(b),
               let first = UnicodeScalar(a), let second = UnicodeScalar(b) {
                return String(String.UnicodeScalarView([first, second]))
            }
        }
        let lowered = name.lowercased()
        let table: [(needles: [String], flag: String)] = [
            (["нидерланд", "netherlands", "nederland", " ams", "amsterdam"], "🇳🇱"),
            (["герман", "germany", "deutsch", " frankfurt", " fra "], "🇩🇪"),
            (["финлянд", "finland", " helsinki", " hel "], "🇫🇮"),
            (["росси", "russia", "москв", "moscow", "спб", "санкт"], "🇷🇺"),
            (["казахстан", "kazakhstan", "алмат", "almaty"], "🇰🇿"),
            (["польш", "poland", "warsaw", "варшав"], "🇵🇱"),
            (["сша", "usa", "united states", "new york", "нью-йорк", " los angeles", "миами", "miami"], "🇺🇸"),
            (["великобритан", "britain", "london", "лондон", " uk ", "united kingdom"], "🇬🇧"),
            (["франци", "france", "paris", "париж"], "🇫🇷"),
            (["япони", "japan", "tokyo", "токио"], "🇯🇵"),
            (["сингапур", "singapore"], "🇸🇬"),
            (["турци", "turkey", "türkiye", "istanbul", "стамбул"], "🇹🇷"),
            (["швеци", "sweden", "stockholm"], "🇸🇪"),
            (["швейцар", "switzerland", "zurich"], "🇨🇭"),
            (["австри", "austria", "vienna", "вена"], "🇦🇹"),
            (["чехи", "czech", "prague", "праг"], "🇨🇿"),
            (["испани", "spain", "madrid"], "🇪🇸"),
            (["итали", "italy", "rome", "милан", "milan"], "🇮🇹"),
            (["канада", "canada", "toronto"], "🇨🇦"),
            (["австрали", "australia", "sydney"], "🇦🇺"),
            (["украин", "ukraine", "киев", "kyiv"], "🇺🇦"),
            (["белорус", "belarus", "минск", "minsk"], "🇧🇾"),
            (["армени", "armenia", "erevan", "ереван"], "🇦🇲"),
            (["грузи", "georgia", "тбилиси", "tbilisi"], "🇬🇪"),
            (["узбекистан", "uzbekistan", "ташкент", "tashkent"], "🇺🇿"),
            (["кипр", "cyprus"], "🇨🇾"),
            (["румын", "romania", "bucharest"], "🇷🇴"),
            (["болгар", "bulgaria", "sofia"], "🇧🇬"),
            (["литва", "lithuania", "vilnius"], "🇱🇹"),
            (["латви", "latvia", "riga"], "🇱🇻"),
            (["эстони", "estonia", "tallinn"], "🇪🇪"),
            (["норвег", "norway", "oslo"], "🇳🇴"),
            (["дани", "denmark", "copenhagen"], "🇩🇰"),
            (["ирланд", "ireland", "dublin"], "🇮🇪"),
            (["португал", "portugal", "lisbon"], "🇵🇹"),
            (["греци", "greece", "athens"], "🇬🇷"),
            (["китай", "china", "hong kong", "гонконг"], "🇭🇰"),
            (["корея", "korea", "seoul"], "🇰🇷"),
            (["инди", "india", "mumbai"], "🇮🇳"),
            (["бразили", "brazil"], "🇧🇷"),
            (["аргентин", "argentina"], "🇦🇷"),
            (["чили", "chile"], "🇨🇱"),
            (["мексик", "mexico"], "🇲🇽"),
            (["оаэ", "uae", "dubai", "дубай"], "🇦🇪"),
            (["израиль", "israel"], "🇮🇱"),
            (["юар", "south africa"], "🇿🇦"),
            (["нигери", "nigeria"], "🇳🇬"),
            (["кени", "kenya"], "🇰🇪"),
        ]
        for entry in table where entry.needles.contains(where: { lowered.contains($0) }) {
            return entry.flag
        }
        // Двухбуквенные ISO-коды как отдельное слово: "NL", "DE-01", ...
        let words = lowered.split(whereSeparator: { !$0.isLetter })
        let codes: [String: String] = [
            "nl": "🇳🇱", "de": "🇩🇪", "fi": "🇫🇮", "ru": "🇷🇺", "kz": "🇰🇿",
            "pl": "🇵🇱", "us": "🇺🇸", "gb": "🇬🇧", "uk": "🇬🇧", "fr": "🇫🇷",
            "jp": "🇯🇵", "sg": "🇸🇬", "tr": "🇹🇷", "se": "🇸🇪", "ch": "🇨🇭",
            "at": "🇦🇹", "cz": "🇨🇿", "es": "🇪🇸", "it": "🇮🇹", "ca": "🇨🇦",
            "au": "🇦🇺", "ua": "🇺🇦", "by": "🇧🇾", "am": "🇦🇲", "ge": "🇬🇪",
            "uz": "🇺🇿", "cy": "🇨🇾", "ro": "🇷🇴", "bg": "🇧🇬", "lt": "🇱🇹",
            "lv": "🇱🇻", "ee": "🇪🇪", "no": "🇳🇴", "dk": "🇩🇰", "ie": "🇮🇪",
            "pt": "🇵🇹", "gr": "🇬🇷", "hk": "🇭🇰", "kr": "🇰🇷", "in": "🇮🇳"
        ]
        for word in words where word.count == 2 {
            if let flag = codes[String(word)] { return flag }
        }
        return "🌐"
    }
}

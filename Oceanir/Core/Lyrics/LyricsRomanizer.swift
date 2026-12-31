import Foundation

/// Offline Romanization & Word-by-Word Karaoke Syllable Timing Engine.
/// Converts Japanese, Korean, Mandarin, Arabic, Cyrillic, and Thai scripts into readable Latin
/// using Apple's native ICU StringTransform with zero external dependencies.
enum LyricsRomanizer {
    struct KaraokeWord: Identifiable, Hashable, Sendable {
        let id: Int
        let text: String
        let startTime: Double
        let endTime: Double
    }

    /// Returns `true` if the line contains non-Latin scripts worth romanizing.
    static func needsRomanization(_ text: String) -> Bool {
        for scalar in text.unicodeScalars {
            let v = scalar.value
            // CJK, Hiragana, Katakana, Hangul, Arabic, Cyrillic, Thai
            if (0x3040...0x30FF).contains(v) ||
               (0x4E00...0x9FFF).contains(v) ||
               (0xAC00...0xD7AF).contains(v) ||
               (0x0600...0x06FF).contains(v) ||
               (0x0400...0x04FF).contains(v) ||
               (0x0E00...0x0E7F).contains(v) {
                return true
            }
        }
        return false
    }

    /// Deterministically romanizes non-Latin lyrics to Latin script offline.
    static func romanize(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, needsRomanization(trimmed) else { return nil }
        let latin = trimmed.applyingTransform(.toLatin, reverse: false) ?? trimmed
        let stripped = latin.applyingTransform(.stripCombiningMarks, reverse: false) ?? latin
        let cleaned = stripped.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty || cleaned == trimmed ? nil : cleaned
    }

    /// Splits a synced lyric line into proportional word-by-word karaoke cues between `startTime` and `endTime`.
    static func karaokeWords(for text: String, startTime: Double, endTime: Double) -> [KaraokeWord] {
        let tokens = text.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        guard !tokens.isEmpty else { return [] }
        let duration = max(0.4, endTime - startTime)
        let totalChars = max(1, tokens.reduce(0) { $0 + max(1, $1.count) })

        var cursor = startTime
        var result: [KaraokeWord] = []
        for (index, token) in tokens.enumerated() {
            let weight = Double(max(1, token.count)) / Double(totalChars)
            let wordDuration = duration * weight
            let end = index == tokens.count - 1 ? max(cursor + 0.1, endTime) : cursor + wordDuration
            result.append(KaraokeWord(id: index, text: token, startTime: cursor, endTime: end))
            cursor = end
        }
        return result
    }
}

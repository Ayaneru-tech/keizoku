//
//  ContentFilter.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2026/01/06.
//

import Foundation

/// コンテンツフィルタリングを管理するクラス
class ContentFilter {
    
    /// 禁止ワードリスト（日本語）
    private static let prohibitedWords: [String] = [
        // 誹謗中傷・差別的表現
        "バカ", "馬鹿", "ばか", "アホ", "あほ", "クズ", "くず",
        "死ね", "しね", "殺す", "ころす", "消えろ", "きえろ",
        "うざい", "ウザい", "うぜえ", "キモい", "きもい",
        
        // 差別的表現
        "差別", "ブス", "ぶす", "デブ", "でぶ", "ハゲ", "はげ",
        
        // 暴力的表現
        "暴力", "ぼうりょく", "襲う", "おそう", "攻撃", "こうげき",
        
        // 性的表現
        "セックス", "せっくす", "エロ", "えろ",
        
        // その他不適切な表現
        "詐欺", "さぎ", "騙す", "だます",
        
        // 個人情報関連の警告ワード
        "電話番号", "住所", "じゅうしょ", "メールアドレス",
        
        // スパム関連
        "絶対稼げる", "今すぐ", "無料", "クリック", "URL"
    ]
    
    /// コンテンツに不適切な言葉が含まれているかチェック
    /// - Parameter text: チェックするテキスト
    /// - Returns: (isClean: 適切かどうか, detectedWords: 検出された禁止ワード)
    static func checkContent(_ text: String) -> (isClean: Bool, detectedWords: [String]) {
        let lowercasedText = text.lowercased()
        var detected: [String] = []
        
        for word in prohibitedWords {
            if lowercasedText.contains(word.lowercased()) {
                detected.append(word)
            }
        }
        
        return (detected.isEmpty, detected)
    }
    
    /// URLが含まれているかチェック（スパム対策）
    /// - Parameter text: チェックするテキスト
    /// - Returns: URLが含まれているかどうか
    static func containsURL(_ text: String) -> Bool {
        let urlPattern = "(https?://[^\\s]+)|(www\\.[^\\s]+)|([a-zA-Z0-9]+\\.(com|net|org|jp|co\\.jp)[^\\s]*)"
        let regex = try? NSRegularExpression(pattern: urlPattern, options: .caseInsensitive)
        let range = NSRange(location: 0, length: text.utf16.count)
        return regex?.firstMatch(in: text, options: [], range: range) != nil
    }
    
    /// メールアドレスが含まれているかチェック（個人情報保護）
    /// - Parameter text: チェックするテキスト
    /// - Returns: メールアドレスが含まれているかどうか
    static func containsEmail(_ text: String) -> Bool {
        let emailPattern = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"
        let regex = try? NSRegularExpression(pattern: emailPattern, options: [])
        let range = NSRange(location: 0, length: text.utf16.count)
        return regex?.firstMatch(in: text, options: [], range: range) != nil
    }
    
    /// 電話番号が含まれているかチェック（個人情報保護）
    /// - Parameter text: チェックするテキスト
    /// - Returns: 電話番号が含まれているかどうか
    static func containsPhoneNumber(_ text: String) -> Bool {
        // 日本の電話番号パターン（ハイフンあり・なし両方）
        let phonePattern = "(0\\d{1,4}-?\\d{1,4}-?\\d{4})|([0-9]{10,11})"
        let regex = try? NSRegularExpression(pattern: phonePattern, options: [])
        let range = NSRange(location: 0, length: text.utf16.count)
        return regex?.firstMatch(in: text, options: [], range: range) != nil
    }
    
    /// 包括的なコンテンツチェック
    /// - Parameter text: チェックするテキスト
    /// - Returns: (isValid: 投稿可能か, reason: 不適切な理由)
    static func validateContent(_ text: String) -> (isValid: Bool, reason: String?) {
        // 空白チェック
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return (false, "投稿内容を入力してください")
        }
        
        // 禁止ワードチェック
        let (isClean, detectedWords) = checkContent(text)
        if !isClean {
            return (false, "不適切な表現が含まれています: \(detectedWords.first ?? "")")
        }
        
        // URLチェック
        if containsURL(text) {
            return (false, "URLの投稿は禁止されています")
        }
        
        // メールアドレスチェック
        if containsEmail(text) {
            return (false, "メールアドレスの投稿は禁止されています")
        }
        
        // 電話番号チェック
        if containsPhoneNumber(text) {
            return (false, "電話番号の投稿は禁止されています")
        }
        
        // 長すぎるチェック（スパム対策）
        if trimmed.count > 500 {
            return (false, "投稿は500文字以内にしてください")
        }
        
        return (true, nil)
    }
}

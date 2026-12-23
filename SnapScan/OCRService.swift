//
//  OCRService.swift
//  SnapScan
//
//  Created by student on 23/12/26.
//

//import Foundation
import UIKit
import Vision

enum OCRService {
    static func extractText(from image: UIImage) async -> String {
        guard let cgImage = image.cgImage else { return "" }

        return await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
                let lines = (request.results ?? []).compactMap {
                    $0.topCandidates(1).first?.string
                }
                return lines.joined(separator: "\n")
            } catch {
                return ""
            }
        }.value
    }

    static func guessTotal(from text: String) -> String {
        let pattern = #"\b\d{1,3}(?:,\d{3})*\.\d{2}\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return "" }
        let range = NSRange(text.startIndex..., in: text)
        let matches = regex.matches(in: text, range: range).compactMap { match -> Double? in
            guard let r = Range(match.range, in: text) else { return nil }
            return Double(text[r].replacingOccurrences(of: ",", with: ""))
        }
        guard let largest = matches.max() else { return "" }
        return String(format: "%.2f", largest)
    }

    static func guessStoreName(from text: String) -> String {
        text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first(where: { $0.count >= 3 }) ?? "Unknown Store"
    }
}

import Foundation

/// "Quick edits · AI" — tighten a note in place from the editor.
///
/// v1 ships a deterministic local tidy (offline, no key). Swap in an
/// LLM-backed editor (user's API key) behind this protocol for real rewriting.
protocol QuickEditor {
    func tidy(_ text: String) -> String
}

struct LocalTidy: QuickEditor {
    func tidy(_ text: String) -> String {
        // Reuse the deterministic clean pass: trim, collapse whitespace,
        // strip leading filler, capitalize. Never invents content.
        AutoStructure.clean(text)
    }
}

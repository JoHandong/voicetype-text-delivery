import VoiceTypeTextDelivery

@MainActor
final class DemoEditor: TextDeliveryTarget {
    let focusedTarget: String? = "demo-editor"
    private(set) var text: String
    private var clipboard = ""
    private var insertedTarget: String?

    init(text: String) {
        self.text = text
    }

    func copy(_ text: String) -> Bool {
        insertedTarget = nil
        clipboard = text
        return true
    }

    func dispatchPaste(to target: String) -> Bool {
        guard target == focusedTarget, !clipboard.isEmpty else { return false }
        text += clipboard
        insertedTarget = target
        return true
    }

    func confirmsInsertion(in target: String) async -> Bool {
        insertedTarget == target
    }
}

let editor = DemoEditor(text: "Existing editor text. ")
let outcome = await deliverText("VoiceType sample", using: editor)
print("outcome: \(outcome)")
print("editor: \(editor.text)")

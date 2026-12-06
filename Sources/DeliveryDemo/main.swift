import VoiceTypeTextDelivery

@MainActor
final class DemoEditor: TextDeliveryTarget {
    let focusedTarget: String? = "demo-editor"
    private(set) var text = ""
    private var clipboard = ""

    func copy(_ text: String) -> Bool {
        clipboard = text
        return true
    }

    func dispatchPaste(to target: String) -> Bool {
        guard target == focusedTarget else { return false }
        text += clipboard
        return true
    }

    func confirmsInsertion(in target: String) async -> Bool {
        focusedTarget == target && text == clipboard && !text.isEmpty
    }
}

let editor = DemoEditor()
let outcome = await deliverText("VoiceType sample", using: editor)
print("outcome: \(outcome)")
print("editor: \(editor.text)")

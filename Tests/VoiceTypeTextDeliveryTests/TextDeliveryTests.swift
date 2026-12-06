import Testing
@testable import VoiceTypeTextDelivery

@MainActor
private final class SimulatedTarget: TextDeliveryTarget {
    var focusedTarget: Int? = 1
    var acceptsCopy = true
    var canDispatch = true
    var hasConfirmation = true
    var changesFocusOnCopy = false
    private(set) var clipboard = "previous payload"
    private(set) var pastes: [Int] = []
    private(set) var confirmations: [Int] = []

    func copy(_ text: String) -> Bool {
        guard acceptsCopy else { return false }
        clipboard = text
        if changesFocusOnCopy { focusedTarget = 2 }
        return true
    }

    func dispatchPaste(to target: Int) -> Bool {
        guard canDispatch && target == focusedTarget else { return false }
        pastes.append(target)
        return true
    }

    func confirmsInsertion(in target: Int) async -> Bool {
        confirmations.append(target)
        return hasConfirmation
    }
}

@MainActor
struct TextDeliveryTests {
    @Test func confirmedInsertionUsesTheOriginalTarget() async {
        let target = SimulatedTarget()
        #expect(await deliverText("새 문장", using: target) == .inserted)
        #expect(target.clipboard == "새 문장")
        #expect(target.pastes == [1])
        #expect(target.confirmations == [1])
    }

    @Test func copyFailureDoesNotPasteStaleClipboard() async {
        let target = SimulatedTarget()
        target.acceptsCopy = false
        #expect(await deliverText("sample", using: target) == .clipboardWriteFailed)
        #expect(target.clipboard == "previous payload")
        #expect(target.pastes.isEmpty)
        #expect(target.confirmations.isEmpty)
    }

    @Test func noFocusedTargetLeavesTextOnClipboard() async {
        let target = SimulatedTarget()
        target.focusedTarget = nil
        #expect(await deliverText("sample", using: target) == .copied)
        #expect(target.clipboard == "sample")
        #expect(target.pastes.isEmpty)
    }

    @Test func targetChangeDoesNotPasteIntoAnotherApplication() async {
        let target = SimulatedTarget()
        target.changesFocusOnCopy = true
        #expect(await deliverText("sample", using: target) == .copied)
        #expect(target.clipboard == "sample")
        #expect(target.pastes.isEmpty)
    }

    @Test func declinedDispatchDoesNotAskForConfirmation() async {
        let target = SimulatedTarget()
        target.canDispatch = false
        #expect(await deliverText("sample", using: target) == .copied)
        #expect(target.confirmations.isEmpty)
    }

    @Test func unconfirmedPasteIsReportedAndNeverRetried() async {
        let target = SimulatedTarget()
        target.hasConfirmation = false
        #expect(await deliverText("sample", using: target) == .pasteUnconfirmed)
        #expect(target.pastes == [1])
        #expect(target.confirmations == [1])
    }
}

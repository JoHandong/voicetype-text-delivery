import Testing
@testable import VoiceTypeTextDelivery

@MainActor
private final class SimulatedTarget: TextDeliveryTarget {
    private var focus: Int? = 1
    private(set) var focusReads = 0
    var cancelsOnFocusRead: Int?
    var focusedTarget: Int? {
        get {
            focusReads += 1
            if focusReads == cancelsOnFocusRead {
                withUnsafeCurrentTask { $0?.cancel() }
            }
            return focus
        }
        set { focus = newValue }
    }
    var acceptsCopy = true
    var canDispatch = true
    var hasConfirmation = true
    var cancelsOnCopy = false
    var cancelsAfterDispatch = false
    var changesFocusOnCopy = false
    var replacesClipboardOnCopy = false
    var replacesClipboardOnDispatch = false
    private(set) var clipboard = "previous payload"
    private(set) var pastes: [Int] = []
    private(set) var confirmations: [Int] = []
    private(set) var confirmationObservedCancellation = false
    private(set) var ownsCopiedPayload = false

    var clipboardStillContainsCopiedText: Bool? { ownsCopiedPayload }

    func copy(_ text: String) -> Bool {
        guard acceptsCopy else { return false }
        clipboard = text
        ownsCopiedPayload = true
        if cancelsOnCopy { withUnsafeCurrentTask { $0?.cancel() } }
        if replacesClipboardOnCopy { replaceClipboard() }
        if changesFocusOnCopy { focusedTarget = 2 }
        return true
    }

    func dispatchPaste(to target: Int) -> Bool {
        if replacesClipboardOnDispatch {
            replaceClipboard()
            return false
        }
        guard canDispatch && target == focusedTarget else { return false }
        pastes.append(target)
        if cancelsAfterDispatch { withUnsafeCurrentTask { $0?.cancel() } }
        return true
    }

    private func replaceClipboard() {
        clipboard = "new clipboard payload"
        ownsCopiedPayload = false
    }

    func confirmsInsertion(in target: Int) async -> Bool {
        confirmations.append(target)
        confirmationObservedCancellation = Task.isCancelled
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

    @Test func emptyTextPreservesClipboardAndDoesNotPaste() async {
        let target = SimulatedTarget()
        #expect(await deliverText("", using: target) == .emptyInput)
        #expect(target.focusReads == 0)
        #expect(target.clipboard == "previous payload")
        #expect(target.pastes.isEmpty)
        #expect(target.confirmations.isEmpty)
    }

    @Test func whitespaceOnlyTextIsDeliveredAsWritten() async {
        let target = SimulatedTarget()
        let whitespace = " \n"
        #expect(await deliverText(whitespace, using: target) == .inserted)
        #expect(target.clipboard == whitespace)
        #expect(target.pastes == [1])
    }

    @Test(arguments: ["cancelled sample", ""])
    func cancellationBeforeCopyPreservesClipboard(_ text: String) async {
        let target = SimulatedTarget()
        let outcome = await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return await deliverText(text, using: target)
        }.value

        #expect(outcome == .cancelledBeforeCopy)
        #expect(target.focusReads == 0)
        #expect(target.clipboard == "previous payload")
        #expect(target.pastes.isEmpty)
        #expect(target.confirmations.isEmpty)
    }

    @Test func cancellationDuringInitialFocusReadPreservesClipboard() async {
        let target = SimulatedTarget()
        target.cancelsOnFocusRead = 1
        let outcome = await Task {
            await deliverText("sample", using: target)
        }.value

        #expect(outcome == .cancelledBeforeCopy)
        #expect(target.clipboard == "previous payload")
        #expect(target.pastes.isEmpty)
        #expect(target.confirmations.isEmpty)
    }

    @Test func cancellationDuringFocusRecheckLeavesFallbackAndDoesNotPaste() async {
        let target = SimulatedTarget()
        target.cancelsOnFocusRead = 2
        let outcome = await Task {
            await deliverText("sample", using: target)
        }.value

        #expect(outcome == .copied)
        #expect(target.clipboard == "sample")
        #expect(target.pastes.isEmpty)
        #expect(target.confirmations.isEmpty)
    }

    @Test func cancellationDuringCopyLeavesFallbackAndDoesNotPaste() async {
        let target = SimulatedTarget()
        target.cancelsOnCopy = true
        let outcome = await Task {
            await deliverText("copied sample", using: target)
        }.value

        #expect(outcome == .copied)
        #expect(target.clipboard == "copied sample")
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

    @Test func replacedClipboardAfterCopyIsNotReportedAsFallback() async {
        let target = SimulatedTarget()
        target.replacesClipboardOnCopy = true
        #expect(await deliverText("sample", using: target) == .clipboardReplaced)
        #expect(target.clipboard == "new clipboard payload")
        #expect(target.pastes.isEmpty)
        #expect(target.confirmations.isEmpty)
    }

    @Test func declinedPasteWithNewClipboardIsNotReportedAsFallback() async {
        let target = SimulatedTarget()
        target.replacesClipboardOnDispatch = true
        #expect(await deliverText("sample", using: target) == .clipboardReplaced)
        #expect(target.clipboard == "new clipboard payload")
        #expect(target.pastes.isEmpty)
        #expect(target.confirmations.isEmpty)
    }

    @Test func unconfirmedPasteIsReportedAndNeverRetried() async {
        let target = SimulatedTarget()
        target.hasConfirmation = false
        #expect(await deliverText("sample", using: target) == .pasteUnconfirmed)
        #expect(target.pastes == [1])
        #expect(target.confirmations == [1])
    }

    @Test(arguments: [true, false])
    func cancellationAfterDispatchUsesTheAdapterConfirmation(_ hasConfirmation: Bool) async {
        let target = SimulatedTarget()
        target.cancelsAfterDispatch = true
        target.hasConfirmation = hasConfirmation
        let outcome = await Task {
            await deliverText("sample", using: target)
        }.value

        #expect(outcome == (hasConfirmation ? .inserted : .pasteUnconfirmed))
        #expect(target.pastes == [1])
        #expect(target.confirmations == [1])
        #expect(target.confirmationObservedCancellation)
    }
}

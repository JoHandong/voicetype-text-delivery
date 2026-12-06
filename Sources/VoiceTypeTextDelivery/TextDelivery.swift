/// The outcome of an attempted delivery.
public enum DeliveryOutcome: Equatable, Sendable {
    /// Cancellation was observed before copying. No paste was dispatched.
    case cancelledBeforeCopy
    /// The input string was empty. No clipboard write or paste was attempted.
    case emptyInput
    /// The clipboard write failed. No paste was dispatched.
    case clipboardWriteFailed
    /// The clipboard write succeeded with no known replacement. No paste was dispatched.
    case copied
    /// The clipboard no longer contains this attempt's text. No paste was dispatched.
    case clipboardReplaced
    /// A paste was dispatched, but the target did not confirm receipt.
    case pasteUnconfirmed
    /// The target confirmed receipt.
    case inserted
}

/// A host-provided, single-attempt text delivery adapter.
@MainActor
public protocol TextDeliveryTarget {
    associatedtype Focus: Equatable & Sendable

    var focusedTarget: Focus? { get }
    func copy(_ text: String) -> Bool

    /// Check whether this attempt's copied text remains available.
    /// Return nil when the adapter cannot verify clipboard ownership.
    var clipboardStillContainsCopiedText: Bool? { get }

    /// Verify the target is still active before dispatching. Return false only
    /// if no paste was dispatched. A host must keep this check and dispatch
    /// together and must also verify its clipboard write still owns the payload.
    func dispatchPaste(to target: Focus) -> Bool

    /// Return true only when this attempt has positive evidence of insertion
    /// in the requested target. This method must not send a second paste.
    func confirmsInsertion(in target: Focus) async -> Bool
}

public extension TextDeliveryTarget {
    var clipboardStillContainsCopiedText: Bool? { nil }
}

/// A result keeps a usable clipboard fallback separate from confirmed insertion.
@MainActor
public func deliverText<T: TextDeliveryTarget>(
    _ text: String, using target: T
) async -> DeliveryOutcome {
    guard !Task.isCancelled else { return .cancelledBeforeCopy }
    guard !text.isEmpty else { return .emptyInput }
    let originalFocus = target.focusedTarget
    guard !Task.isCancelled else { return .cancelledBeforeCopy }
    guard target.copy(text) else { return .clipboardWriteFailed }
    guard target.clipboardStillContainsCopiedText != false else { return .clipboardReplaced }
    guard !Task.isCancelled, let originalFocus,
          target.focusedTarget == originalFocus,
          !Task.isCancelled,
          target.dispatchPaste(to: originalFocus)
    else { return target.clipboardStillContainsCopiedText == false ? .clipboardReplaced : .copied }

    let confirmed = await target.confirmsInsertion(in: originalFocus)
    return confirmed ? .inserted : .pasteUnconfirmed
}

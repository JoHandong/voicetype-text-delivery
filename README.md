# VoiceType Text Delivery

A Swift package for testing the handoff from a text-producing application to a focused editor. It models clipboard failure, focus changes, and paste acknowledgement with an injected target adapter. The demo and tests use in-memory state and synthetic text.

| Scenario | Result |
| --- | --- |
| The task is already cancelled before the clipboard write | Cancellation, with no clipboard write or paste |
| The input string is empty | Empty input, with no clipboard write or paste |
| Clipboard write fails | Clipboard failure, with no paste dispatched |
| The editor is missing, focus changes, or dispatch is declined, with no known clipboard replacement | Clipboard fallback |
| The adapter detects that the clipboard was replaced before any paste | Clipboard replaced, with no paste dispatched |
| A paste is dispatched without confirmation | Unconfirmed insertion, with no automatic retry |
| The editor confirms receipt | Confirmed insertion |

## Run locally

Use Swift 6 or later. On macOS, the package supports macOS 14 and later.

```sh
swift test
swift run delivery-demo
```

The demo prints the outcome and the text in its simulated editor. It does not request microphone, Accessibility, or clipboard permissions.

## Integrate with an app

Implement `TextDeliveryTarget` on the main actor and pass it to `deliverText(_:using:)`. In your adapter, check the active editor and clipboard ownership immediately before dispatch, and return positive acknowledgement only for the current attempt. Use the demo as an adapter example. Native event delivery and the editor's acknowledgement mechanism belong to the host app and need separate integration tests.

If the host can verify its clipboard write, implement `clipboardStillContainsCopiedText` so the delivery can report `.clipboardReplaced` when the fallback is no longer available. The default is `nil` (unknown); in that case `.copied` reports a successful write without re-verifying the clipboard.

Delivery checks cancellation before consulting the adapter and after each focus read. Cancellation before the write returns `.cancelledBeforeCopy`. Cancellation observed after a successful write skips dispatch and reports the resulting clipboard status. Handle all `DeliveryOutcome` cases in exhaustive switches.

An empty string returns `.emptyInput` before the adapter is called. Nonempty text, including spaces and newlines, is delivered as written.

When reporting a bug, include the Swift version, expected and actual outcomes, and a synthetic input sample. Avoid attaching credentials, personal clipboard contents, or full system logs.

[MIT License](LICENSE)

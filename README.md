# VoiceType Text Delivery

A Swift package for testing the handoff from a text-producing application to a focused editor. It models clipboard failure, focus changes, and paste acknowledgement with an injected target adapter. The demo and tests use in-memory state and synthetic text.

| Scenario | Result |
| --- | --- |
| Clipboard write fails | Clipboard failure, with no paste dispatched |
| The editor is missing, focus changes, or dispatch is declined | The new text remains available through the clipboard fallback |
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

When reporting a bug, include the Swift version, expected and actual outcomes, and a synthetic input sample. Avoid attaching credentials, personal clipboard contents, or full system logs.

[MIT License](LICENSE)

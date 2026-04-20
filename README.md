# swift-licm-hang-issue

Minimal reproducer for a SIL loop-invariant code motion (LICM) hang on Xcode 26.4.

A minimal Swift Package that causes `swift-frontend` to hang forever
inside the SIL loop-invariant code motion pass during Release builds on
Xcode 26.4.1. Xcode 26.2 compiles the same code in a few seconds.

## Environment

- Xcode: **26.4.1 (17E202)** — hangs
- Xcode: 26.2 — OK
- Swift: 6.3.1 (swiftlang-6.3.1.1.2)
- Target: `arm64-apple-ios15.0`, optimization `-O`, whole-module
- Package: swift-tools-version 6.1

## Reproduce

```sh
xcodebuild \
    -scheme swift-licm-hang-issue \
    -configuration Release \
    -destination 'generic/platform=iOS' \
    -sdk iphoneos \
    build
```

Or use the provided helper:

```sh
./reproduce.sh
```

`swift-frontend` never returns. Confirm it is stuck in the LICM pass:

```sh
sample $(pgrep -f 'swift-frontend.*Repro.swift') 3
```

Expected stack frame (observed on 26.4.1):

```
2183 closure #1 in variable initialization expression of
     loopInvariantCodeMotionPass  (in swift-frontend) + 204
```

## Workarounds

1. **Hoist the array literal out of the loop.** Compare `startHanging()`
   (hangs) and `startFixed()` (OK) in `Sources/LICMHangIssue/Repro.swift`.
   Only the position of the `[Notification.Name]` literal differs.

2. **Disable the loop-invariant code motion pass** for the release configuration:
   ```swift
   .unsafeFlags(
       ["-Xllvm", "-sil-disable-pass=loop-invariant-code-motion"],
       .when(configuration: .release)
   )
   ```

## Triggering pattern

A custom global actor, a `while true` loop inside a nested
`Task { @MyGlobalActor in ... }`, an array literal of `Notification.Name`
values **captured inside the loop body** that is passed into a
`@MainActor`-isolated initializer via `await`, followed by an
`await` on a cross-actor property compared against an enum case in a
ternary, twice (before and inside a `switch` on another `await` result).

Dropping any of those ingredients (or hoisting the array literal) makes
the compile finish.

## Files

- `Package.swift` — trivial SPM manifest targeting iOS 15 / macOS 12.
- `Sources/LICMHangIssue/Repro.swift` — both the hanging and the fixed
  version in a single file for easy diffing.

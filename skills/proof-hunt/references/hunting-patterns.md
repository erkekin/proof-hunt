# High-Yield Bug & Optimization Pattern Catalog

Every pattern below has produced real, confirmed bugs in major open-source codebases (Swift stdlib, SwiftNIO, SwiftProtobuf, Vapor, Swift System, Apple Container, Swift Foundation, ZIPFoundation, Tuist, Danger).

---

## 1. Fast-Path vs. Slow-Path Divergence
**What to look for:** Any function with a size threshold (`> 512`, `>= 16`), an ASCII/SIMD/aligned fast path, or a `switch` fast path for common cases alongside a generic fallback.

**Questions to ask:**
- Does the fast path check *every* validation flag the slow path checks (e.g., strict padding, canonical bits, null bytes)?
- Are tuple elements in the fast-path `switch` in the exact same order as the `case` patterns?
- Does the fast path handle empty, 1-element, and exact-chunk-boundary inputs identically to the slow path?

**Real examples:**
- `vapor/vapor#3661`: Base64 `> 512`-byte fast path ignored `checkPad` and RFC 4648 §3.5 non-zero pad bits.
- `apple/swift-nio#3828`: `HTTPEncoder.write(version:)` switched on `(version.minor, version.major)` before `case (1, 0): "HTTP/1.0"` — corrupting `HTTP/0.1` to `"HTTP/1.0"` and causing `HTTP/1.0` to miss the static-string fast path.

---

## 2. Post-Loop Exhaustion & Copy-Paste Iterator Bugs
**What to look for:** Two-iterator comparison loops (`while let a = iterA.next()`) followed by a trailing exhaustion guard.

**Questions to ask:**
- After `while let a = iterA.next()` exits, does the trailing `guard` check `iterB.next() == nil` — or did the author accidentally re-check `iterA.next() == nil`?
- Is the relation symmetric (`eq(a, b) == eq(b, a)`)? Test proper prefixes (`""` vs `"a"`, `"a"` vs `"ab"`).

**Real example:**
- `swiftlang/swift#95588`: `UTF8Span.unicodeScalarsEqual(to:)` and `charactersEqual(to:)` checked `scalars.next() == nil` / `chars.next() == nil` after exiting `while let ... = scalars.next()`, making any prefix `UTF8Span` falsely equal to any longer sequence.

---

## 3. Speculative Parser Missing Cursor Rewind
**What to look for:** Scanners/tokenizers with `tryParseX()` helpers that return `nil` on failure so the caller can fall back to `tryParseY()`.

**Questions to ask:**
- On *every* `return nil` path (including after a helper like `utf8ToDouble` fails), is the cursor/index rewound (`p = start`) before returning `nil`?
- Does `skipWhitespace()` run before checking whether the parse succeeded?

**Real example:**
- `apple/swift-protobuf#2377`: `TextFormatScanner.tryParseFloatString()` skipped whitespace and returned `nil` without `p = start` when `utf8ToDouble` failed, causing `1..2 nan` and `1e+ inf` to fall through and parse as `NaN` / `Infinity`.

---

## 4. Bitvector, Shift, & 32-Bit / 64-Bit Boundary Bugs
**What to look for:** Bit shifts (`<<`, `>>`, `&<<`), power-of-2 rounding, varint/HPACK integer decoding, DOS/Unix date bit-packing, and `Int` width assumptions.

**Questions to ask:**
- What happens when `shift == bitWidth - 1` (sign bit on signed `Int`) or `shift >= bitWidth`?
- Does `1 << n` overflow on 32-bit platforms (`Int.bitWidth == 32`) even when safe on 64-bit?
- Does subtracting unsigned ring-buffer indices use trapping `-` instead of wrapping `&-` when `tail` wraps past `UInt32.max`?
- Does bit-shifting a signed integer sign-extend into negative values (e.g., bit 31 set for years ≥ 2044)?

**Real examples:**
- `apple/swift-nio-http2#584`: HPACK `decodeInteger` rejected valid 32-bit integers on the final byte (and a naive fix risked `shift == 63` setting the sign bit on 64-bit).
- `apple/swift-nio#3821`: `UInt32.nextPowerOf2ClampedToMax()` overflowed on 32-bit targets.
- `apple/swift-system#450`: `IORing` `UInt32` ring-index subtraction trapped on wraparound (`-` instead of `&-`).
- `weichsel/ZIPFoundation#453`: 32-bit sign extension in DOS `Date.init(dateTime:)` for years 2044–2099.

---

## 5. Rounding, Division, & Parity Bugs
**What to look for:** Floor division (`floorDiv`), negative-numerator/negative-divisor modulo, and split-component rounding (`seconds` + `nanos` / `attoseconds`).

**Questions to ask:**
- For `.toNearestOrEven` (banker's rounding), if you split into `whole` + `fraction` and round only `fraction`, did you lose the parity of `whole`?
- For `floorDiv(a, b)`, test `a == 0, b < 0`, `a == Int.min`, and near-extremum wraparound.

**Real examples:**
- `apple/swift-protobuf#2376`: `Google_Protobuf_Duration(rounding:rule:)` rounded only `attos % 10^9 / 1e9`, breaking `.toNearestOrEven` for every odd-nanosecond halfway value (`1.5 ns` → `1` instead of `2`).
- `swiftlang/swift-foundation#2527`: `_CalendarUtility.floorDiv` mishandled zero numerator with negative divisor and near-extremum wraparound.

---

## 6. Resource, Range, & Input-Validation Edge Cases
**What to look for:** Recursive directory deletion, CLI memory/size parsers, diff/hunk parsers, and negative-index or empty-input handling.

**Questions to ask:**
- Does recursive traversal open subdirectories relative to the right `dirfd` / path?
- Do CLI unit parsers (`MiB`, `GiB`, `speed`) guard against overflow, underflow (`a - b` on unsigned), and out-of-range values?
- Do parsers handle omitted optional counts (e.g., unified diff `,1` omitted on single-line hunks) and pure-padding inputs (`====`)?

**Real examples:**
- `apple/swift-system#449`: POSIX `_recursiveRemove` failed on nested subdirectories.
- `apple/container#2652` & `#2653`: Out-of-range memory sizes and unsigned underflow / `Int64` overflow in speed formatting.
- `danger/swift#679`: `DiffParser.parseChangesSpan` failed on single-line hunks with omitted `,1`.
- `vapor/vapor#3660`: `Base32.relaxed` case-insensitivity and pure-padding `BaseN` inputs.

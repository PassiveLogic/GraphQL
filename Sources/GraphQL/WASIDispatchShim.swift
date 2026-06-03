// WASI (wasm32-unknown-wasip1) ships no libdispatch, so `import Dispatch` and
// the `DispatchQueue` type are unavailable there. GraphQL uses `DispatchQueue`
// in exactly three places, and only ever as a reader/writer lock to make
// shared mutable state thread-safe:
//
//   * Type/Definition.swift — `cacheQueue` / `fieldPropertyQueue` guarding the
//     object-type field/interface caches and field resolve/subscribe storage.
//   * Type/Schema.swift      — `subTypeMapQueue` guarding the subtype-map cache.
//   * Execution/Execute.swift — `errorsQueue` guarding the per-execution error list.
//
// wasm (wasip1) is single-threaded, so there is no concurrent access to
// serialize: running each work item inline is semantically equivalent to the
// concurrent-queue-with-barrier-writes pattern used on Apple/Linux. This shim
// provides a minimal, API-compatible stand-in so those three sources compile
// unchanged on WASI.
//
// It is compiled ONLY when Dispatch is genuinely unavailable. On any platform
// or SDK where `import Dispatch` works (Apple, Linux, or a wasm SDK that bundles
// a libdispatch port), `canImport(Dispatch)` is true, this file is empty, and
// the real `Dispatch.DispatchQueue` is used.
#if !canImport(Dispatch)

/// Single-threaded stand-in for `Dispatch.DispatchQueue` on platforms without
/// libdispatch (WASI). Runs all submitted work synchronously and inline.
struct DispatchQueue: Sendable {
    /// Stand-in for `DispatchQueue.Attributes` (only `.concurrent` is referenced).
    struct Attributes: OptionSet, Sendable {
        let rawValue: Int
        static let concurrent = Attributes(rawValue: 1 << 0)
    }

    init(label: String, attributes: Attributes = []) {}

    @inline(__always)
    func sync<T>(execute work: () throws -> T) rethrows -> T {
        try work()
    }

    @inline(__always)
    func sync<T>(flags: DispatchWorkItemFlags, execute work: () throws -> T) rethrows -> T {
        try work()
    }
}

/// Stand-in for `DispatchWorkItemFlags` (only `.barrier` is referenced).
struct DispatchWorkItemFlags: OptionSet, Sendable {
    let rawValue: Int
    static let barrier = DispatchWorkItemFlags(rawValue: 1 << 0)
}

#endif

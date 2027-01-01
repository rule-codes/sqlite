#if SQL
    import SwiftSyntaxMacrosGenericTestSupport
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang)
    struct `Plugin.Collation Tests` {
        @Test func `a String collation marks its raw buffer decoding unsafe`() {
            expectExpansion {
                """
                @DatabaseCollation
                private func localized(_ lhs: String, _ rhs: String) -> Order.Comparison {
                  Order.Comparison(lhs, rhs)
                }
                """
            } expansion: {
                """
                private func localized(_ lhs: String, _ rhs: String) -> Order.Comparison {
                  Order.Comparison(lhs, rhs)
                }

                private nonisolated var $localized: __macro_local_9localizedfMu_ {
                  #if DEBUG
                  #sourceLocation(file: "test.swift", line: 1)
                  #SQLiteIsolationCheck(collation: localized)
                  #sourceLocation()
                  #endif
                  return __macro_local_9localizedfMu_()
                }

                private nonisolated func __macro_local_9localizedfMu0_(
                  _ arg0: String, _ arg1: String
                ) -> Order.Comparison {
                  localized(arg0, arg1)
                }

                private nonisolated struct __macro_local_9localizedfMu_: SQLite_SQL::SQLite.Collation {
                  public var name: Swift.String {
                    "localized"
                  }
                  public init() {
                  }
                  public func compare(
                    _ lhs: Swift.RawSpan, _ rhs: Swift.RawSpan
                  ) -> Order::Order.Comparison {
                    lhs.withUnsafeBytes { lhs in
                      rhs.withUnsafeBytes { rhs in
                        return unsafe __macro_local_9localizedfMu0_(Swift.String(decoding: lhs, as: Swift.UTF8.self), Swift.String(decoding: rhs, as: Swift.UTF8.self))
                      }
                    }
                  }
                }
                """
            }
        }

        @Test func `a raw buffer collation marks its call unsafe`() {
            expectExpansion {
                """
                @DatabaseCollation
                func bytes(_ lhs: UnsafeRawBufferPointer, _ rhs: UnsafeRawBufferPointer) -> Order.Comparison {
                  .equal
                }
                """
            } expansion: {
                """
                func bytes(_ lhs: UnsafeRawBufferPointer, _ rhs: UnsafeRawBufferPointer) -> Order.Comparison {
                  .equal
                }

                nonisolated var $bytes: __macro_local_5bytesfMu_ {
                  #if DEBUG
                  #sourceLocation(file: "test.swift", line: 1)
                  #SQLiteIsolationCheck(collation: bytes)
                  #sourceLocation()
                  #endif
                  return __macro_local_5bytesfMu_()
                }

                nonisolated func __macro_local_5bytesfMu0_(
                  _ arg0: UnsafeRawBufferPointer, _ arg1: UnsafeRawBufferPointer
                ) -> Order.Comparison {
                  unsafe bytes(arg0, arg1)
                }

                nonisolated struct __macro_local_5bytesfMu_: SQLite_SQL::SQLite.Collation {
                  public var name: Swift.String {
                    "bytes"
                  }
                  public init() {
                  }
                  public func compare(
                    _ lhs: Swift.RawSpan, _ rhs: Swift.RawSpan
                  ) -> Order::Order.Comparison {
                    lhs.withUnsafeBytes { lhs in
                      rhs.withUnsafeBytes { rhs in
                        return unsafe __macro_local_5bytesfMu0_(lhs, rhs)
                      }
                    }
                  }
                }
                """
            }
        }

        @Test func `a UTF8Span collation marks its span construction unsafe`() {
            expectExpansion {
                """
                @DatabaseCollation
                func text(_ lhs: UTF8Span, _ rhs: UTF8Span) -> Order.Comparison {
                  .equal
                }
                """
            } expansion: {
                """
                func text(_ lhs: UTF8Span, _ rhs: UTF8Span) -> Order.Comparison {
                  .equal
                }

                #if DEBUG
                func __macro_local_18textIsolationProbefMu_() {
                }
                #endif

                nonisolated var $text: __macro_local_4textfMu_ {
                  #if DEBUG
                  #sourceLocation(file: "test.swift", line: 1)
                  #SQLiteIsolationCheck(collation: __macro_local_18textIsolationProbefMu_)
                  #sourceLocation()
                  #endif
                  return __macro_local_4textfMu_()
                }

                nonisolated func __macro_local_4textfMu0_(
                  _ arg0: UTF8Span, _ arg1: UTF8Span
                ) -> Order.Comparison {
                  text(arg0, arg1)
                }

                nonisolated struct __macro_local_4textfMu_: SQLite_SQL::SQLite.Collation {
                  public var name: Swift.String {
                    "text"
                  }
                  public init() {
                  }
                  public func compare(
                    _ lhs: Swift.RawSpan, _ rhs: Swift.RawSpan
                  ) -> Order::Order.Comparison {
                    lhs.withUnsafeBytes { lhs in
                      rhs.withUnsafeBytes { rhs in
                        do {
                          let lhsSpan = try unsafe Swift.UTF8Span(validating: lhs.assumingMemoryBound(to: Swift.UInt8.self).span)
                          let rhsSpan = try unsafe Swift.UTF8Span(validating: rhs.assumingMemoryBound(to: Swift.UInt8.self).span)
                          return __macro_local_4textfMu0_(lhsSpan, rhsSpan)
                        } catch {
                          return unsafe lhs.elementsEqual(rhs)
                          ? .equal
                          : lhs.lexicographicallyPrecedes(rhs) ? .less : .greater
                        }
                      }
                    }
                  }
                }
                """
            }
        }

        @Test func `a byte span collation marks its span projection unsafe`() {
            expectExpansion {
                """
                @DatabaseCollation
                func spans(_ lhs: Span<UInt8>, _ rhs: Span<UInt8>) -> Order.Comparison {
                  .equal
                }
                """
            } expansion: {
                """
                func spans(_ lhs: Span<UInt8>, _ rhs: Span<UInt8>) -> Order.Comparison {
                  .equal
                }

                #if DEBUG
                func __macro_local_19spansIsolationProbefMu_() {
                }
                #endif

                nonisolated var $spans: __macro_local_5spansfMu_ {
                  #if DEBUG
                  #sourceLocation(file: "test.swift", line: 1)
                  #SQLiteIsolationCheck(collation: __macro_local_19spansIsolationProbefMu_)
                  #sourceLocation()
                  #endif
                  return __macro_local_5spansfMu_()
                }

                nonisolated func __macro_local_5spansfMu0_(
                  _ arg0: Span<UInt8>, _ arg1: Span<UInt8>
                ) -> Order.Comparison {
                  spans(arg0, arg1)
                }

                nonisolated struct __macro_local_5spansfMu_: SQLite_SQL::SQLite.Collation {
                  public var name: Swift.String {
                    "spans"
                  }
                  public init() {
                  }
                  public func compare(
                    _ lhs: Swift.RawSpan, _ rhs: Swift.RawSpan
                  ) -> Order::Order.Comparison {
                    lhs.withUnsafeBytes { lhs in
                      rhs.withUnsafeBytes { rhs in
                        return unsafe __macro_local_5spansfMu0_(lhs.assumingMemoryBound(to: Swift.UInt8.self).span, rhs.assumingMemoryBound(to: Swift.UInt8.self).span)
                      }
                    }
                  }
                }
                """
            }
        }

        @Test func `a method captures its value, and its labels are kept`() {
            expectExpansion {
                """
                struct Locale {
                  @DatabaseCollation("locale")
                  func compare(left: String, _ right: String) -> Order::Order.Comparison {
                    .equal
                  }
                }
                """
            } expansion: {
                """
                struct Locale {
                  func compare(left: String, _ right: String) -> Order::Order.Comparison {
                    .equal
                  }

                  nonisolated var $compare: __macro_local_7comparefMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(collation: compare)
                    #sourceLocation()
                    #endif
                    return __macro_local_7comparefMu_(self)
                  }

                  nonisolated struct __macro_local_7comparefMu_: SQLite_SQL::SQLite.Collation {
                    public var name: Swift.String {
                      "locale"
                    }
                    private let base: Locale
                    public init(_ base: Locale) {
                      self.base = base
                    }
                    public func compare(
                      _ lhs: Swift.RawSpan, _ rhs: Swift.RawSpan
                    ) -> Order::Order.Comparison {
                      lhs.withUnsafeBytes { lhs in
                        rhs.withUnsafeBytes { rhs in
                          return unsafe base.compare(left: Swift.String(decoding: lhs, as: Swift.UTF8.self), Swift.String(decoding: rhs, as: Swift.UTF8.self))
                        }
                      }
                    }
                  }
                }
                """
            }
        }

        @Test func `a method of a class holds its object weakly`() {
            expectExpansion {
                """
                class Locale {
                  @DatabaseCollation
                  @available(macOS 27, *)
                  public func compare(_ left: Swift.UTF8Span, _ right: Swift.UTF8Span) -> Order.Comparison {
                    .equal
                  }
                }
                """
            } expansion: {
                #"""
                class Locale {
                  @available(macOS 27, *)
                  public func compare(_ left: Swift.UTF8Span, _ right: Swift.UTF8Span) -> Order.Comparison {
                    .equal
                  }

                  #if DEBUG
                  func __macro_local_21compareIsolationProbefMu_() {
                  }
                  #endif

                  @available(macOS 27, *)
                  public nonisolated var $compare: __macro_local_7comparefMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(collation: __macro_local_21compareIsolationProbefMu_)
                    #sourceLocation()
                    #endif
                    return __macro_local_7comparefMu_(self)
                  }

                  @available(macOS 27, *)
                  public nonisolated struct __macro_local_7comparefMu_: SQLite_SQL::SQLite.Collation {
                    public var name: Swift.String {
                      "compare"
                    }
                    private weak var base: Locale?
                    public init(_ base: Locale) {
                      self.base = base
                    }
                    public func compare(
                      _ lhs: Swift.RawSpan, _ rhs: Swift.RawSpan
                    ) -> Order::Order.Comparison {
                      lhs.withUnsafeBytes { lhs in
                        rhs.withUnsafeBytes { rhs in
                          guard let base else {
                            Swift.preconditionFailure(
                              """
                              Failed to invoke 'compare'; 'Locale' was deallocated
                              """
                            )
                          }
                          do {
                            let lhsSpan = try unsafe Swift.UTF8Span(validating: lhs.assumingMemoryBound(to: Swift.UInt8.self).span)
                            let rhsSpan = try unsafe Swift.UTF8Span(validating: rhs.assumingMemoryBound(to: Swift.UInt8.self).span)
                            return base.compare(lhsSpan, rhsSpan)
                          } catch {
                            return unsafe lhs.elementsEqual(rhs)
                            ? .equal
                            : lhs.lexicographicallyPrecedes(rhs) ? .less : .greater
                          }
                        }
                      }
                    }
                  }
                }
                """#
            }
        }

        @Test func `a method in an extension is captured as a closure`() {
            expectExpansion {
                """
                extension Locale {
                  @DatabaseCollation
                  func compare(_ left: UnsafeRawBufferPointer, _ right: UnsafeRawBufferPointer) -> Order.Comparison {
                    .equal
                  }
                }
                """
            } expansion: {
                """
                extension Locale {
                  func compare(_ left: UnsafeRawBufferPointer, _ right: UnsafeRawBufferPointer) -> Order.Comparison {
                    .equal
                  }

                  nonisolated var $compare: __macro_local_7comparefMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(collation: compare)
                    #sourceLocation()
                    #endif
                    return __macro_local_7comparefMu_(compare)
                  }

                  nonisolated struct __macro_local_7comparefMu_: SQLite_SQL::SQLite.Collation {
                    public var name: Swift.String {
                      "compare"
                    }
                    public let body: (UnsafeRawBufferPointer, UnsafeRawBufferPointer) -> Order.Comparison
                    public init(_ body: @escaping (UnsafeRawBufferPointer, UnsafeRawBufferPointer) -> Order.Comparison) {
                      self.body = body
                    }
                    public func compare(
                      _ lhs: Swift.RawSpan, _ rhs: Swift.RawSpan
                    ) -> Order::Order.Comparison {
                      lhs.withUnsafeBytes { lhs in
                        rhs.withUnsafeBytes { rhs in
                          return unsafe self.body(lhs, rhs)
                        }
                      }
                    }
                  }
                }
                """
            }
        }

        @Test func `a static method is called through a function beside it`() {
            expectExpansion {
                """
                enum Locale {
                  @DatabaseCollation
                  nonisolated static func compare(_ left: Span<UInt8>, with right: Span<UInt8>) -> Order.Comparison {
                    .equal
                  }
                }
                """
            } expansion: {
                """
                enum Locale {
                  nonisolated static func compare(_ left: Span<UInt8>, with right: Span<UInt8>) -> Order.Comparison {
                    .equal
                  }

                  #if DEBUG
                  nonisolated static func __macro_local_21compareIsolationProbefMu_() {
                  }
                  #endif

                  static nonisolated var $compare: __macro_local_7comparefMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(collation: __macro_local_21compareIsolationProbefMu_)
                    #sourceLocation()
                    #endif
                    return __macro_local_7comparefMu_()
                  }

                  static nonisolated func __macro_local_7comparefMu0_(
                    _ arg0: Span<UInt8>, _ arg1: Span<UInt8>
                  ) -> Order.Comparison {
                    compare(arg0, with: arg1)
                  }

                  nonisolated struct __macro_local_7comparefMu_: SQLite_SQL::SQLite.Collation {
                    public var name: Swift.String {
                      "compare"
                    }
                    public init() {
                    }
                    public func compare(
                      _ lhs: Swift.RawSpan, _ rhs: Swift.RawSpan
                    ) -> Order::Order.Comparison {
                      lhs.withUnsafeBytes { lhs in
                        rhs.withUnsafeBytes { rhs in
                          return unsafe __macro_local_7comparefMu0_(lhs.assumingMemoryBound(to: Swift.UInt8.self).span, rhs.assumingMemoryBound(to: Swift.UInt8.self).span)
                        }
                      }
                    }
                  }
                }
                """
            }
        }

        @Test func `a property is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseCollation' can only be applied to functions", line: 1, column: 1)
                ]
            ) {
                """
                @DatabaseCollation
                var order: Order.Comparison {
                  .equal
                }
                """
            } expansion: {
                """
                var order: Order.Comparison {
                  .equal
                }
                """
            }
        }

        @Test func `a function without a result is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseCollation' functions must return 'Order.Comparison'", line: 2, column: 11, fixIts: [FixItSpec(message: "Return 'Order.Comparison'")])
                ],
                fixed: """
                    @DatabaseCollation
                    func order(_ left: String, _ right: String) -> Order::Order.Comparison {
                      .equal
                    }
                    """
            ) {
                """
                @DatabaseCollation
                func order(_ left: String, _ right: String) {
                  .equal
                }
                """
            } expansion: {
                """
                func order(_ left: String, _ right: String) {
                  .equal
                }
                """
            }
        }

        @Test func `another result is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseCollation' functions must return 'Order.Comparison'", line: 2, column: 48, fixIts: [FixItSpec(message: "Replace 'Int' with 'Order.Comparison'")])
                ],
                fixed: """
                    @DatabaseCollation
                    func order(_ left: String, _ right: String) -> Order::Order.Comparison {
                      .equal
                    }
                    """
            ) {
                """
                @DatabaseCollation
                func order(_ left: String, _ right: String) -> Int {
                  .equal
                }
                """
            } expansion: {
                """
                func order(_ left: String, _ right: String) -> Int {
                  .equal
                }
                """
            }
        }

        @Test func `an asynchronous function is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseCollation' functions cannot be asynchronous", line: 2, column: 45, fixIts: [FixItSpec(message: "Remove 'async'")])
                ],
                fixed: """
                    @DatabaseCollation
                    func order(_ left: String, _ right: String) -> Order.Comparison {
                      .equal
                    }
                    """
            ) {
                """
                @DatabaseCollation
                func order(_ left: String, _ right: String) async -> Order.Comparison {
                  .equal
                }
                """
            } expansion: {
                """
                func order(_ left: String, _ right: String) async -> Order.Comparison {
                  .equal
                }
                """
            }
        }

        @Test func `a function that can throw is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseCollation' functions cannot throw", line: 2, column: 45, fixIts: [FixItSpec(message: "Remove 'throws'")])
                ],
                fixed: """
                    @DatabaseCollation
                    func order(_ left: String, _ right: String) -> Order.Comparison {
                      .equal
                    }
                    """
            ) {
                """
                @DatabaseCollation
                func order(_ left: String, _ right: String) throws -> Order.Comparison {
                  .equal
                }
                """
            } expansion: {
                """
                func order(_ left: String, _ right: String) throws -> Order.Comparison {
                  .equal
                }
                """
            }
        }

        @Test func `one argument is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseCollation' functions must take two 'String', two 'UnsafeRawBufferPointer', two 'UTF8Span', or two 'Span<UInt8>' arguments", line: 2, column: 11)
                ]
            ) {
                """
                @DatabaseCollation
                func order(_ left: String) -> Order.Comparison {
                  .equal
                }
                """
            } expansion: {
                """
                func order(_ left: String) -> Order.Comparison {
                  .equal
                }
                """
            }
        }

        @Test func `three arguments are refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseCollation' functions must take two 'String', two 'UnsafeRawBufferPointer', two 'UTF8Span', or two 'Span<UInt8>' arguments", line: 2, column: 11)
                ]
            ) {
                """
                @DatabaseCollation
                func order(_ left: String, _ middle: String, _ right: String) -> Order.Comparison {
                  .equal
                }
                """
            } expansion: {
                """
                func order(_ left: String, _ middle: String, _ right: String) -> Order.Comparison {
                  .equal
                }
                """
            }
        }

        @Test func `a variadic argument is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "Variadic arguments are not supported", line: 2, column: 43)
                ]
            ) {
                """
                @DatabaseCollation
                func order(_ left: String, _ right: String...) -> Order.Comparison {
                  .equal
                }
                """
            } expansion: {
                """
                func order(_ left: String, _ right: String...) -> Order.Comparison {
                  .equal
                }
                """
            }
        }

        @Test func `arguments of another type are refused, each at its place`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(
                        message: "'@DatabaseCollation' functions must take two 'String', two 'UnsafeRawBufferPointer', two 'UTF8Span', or two 'Span<UInt8>' arguments",
                        line: 2,
                        column: 20,
                        fixIts: [FixItSpec(message: "Replace 'Int' with 'String'")]
                    ),
                    DiagnosticSpec(
                        message: "'@DatabaseCollation' functions must take two 'String', two 'UnsafeRawBufferPointer', two 'UTF8Span', or two 'Span<UInt8>' arguments",
                        line: 2,
                        column: 34,
                        fixIts: [FixItSpec(message: "Replace 'Double' with 'String'")]
                    ),
                ],
                fixed: """
                    @DatabaseCollation
                    func order(_ left: String, _ right: String) -> Order.Comparison {
                      .equal
                    }
                    """
            ) {
                """
                @DatabaseCollation
                func order(_ left: Int, _ right: Double) -> Order.Comparison {
                  .equal
                }
                """
            } expansion: {
                """
                func order(_ left: Int, _ right: Double) -> Order.Comparison {
                  .equal
                }
                """
            }
        }

        @Test func `arguments of two types are refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(
                        message: "'@DatabaseCollation' functions must take two 'String', two 'UnsafeRawBufferPointer', two 'UTF8Span', or two 'Span<UInt8>' arguments",
                        line: 2,
                        column: 11,
                        fixIts: [FixItSpec(message: "Replace 'String' with 'UTF8Span'")]
                    )
                ],
                fixed: """
                    @DatabaseCollation
                    func order(_ left: UTF8Span, _ right: UTF8Span) -> Order.Comparison {
                      .equal
                    }
                    """
            ) {
                """
                @DatabaseCollation
                func order(_ left: UTF8Span, _ right: String) -> Order.Comparison {
                  .equal
                }
                """
            } expansion: {
                """
                func order(_ left: UTF8Span, _ right: String) -> Order.Comparison {
                  .equal
                }
                """
            }
        }

        @Test func `an argument of the function macro is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "Unexpected argument: isDeterministic", line: 1, column: 20)
                ]
            ) {
                """
                @DatabaseCollation(isDeterministic: true)
                func order(_ left: String, _ right: String) -> Order.Comparison {
                  .equal
                }
                """
            } expansion: {
                """
                func order(_ left: String, _ right: String) -> Order.Comparison {
                  .equal
                }
                """
            }
        }
    }
#endif

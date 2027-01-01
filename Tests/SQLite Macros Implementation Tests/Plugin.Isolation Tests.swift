#if SQL
    import SQLite_Macros_Implementation
    import SwiftSyntax
    import SwiftSyntaxBuilder
    import SwiftSyntaxMacroExpansion
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang)
    struct `Plugin.Isolation Tests` {
        @Test func `a check that passes leaves no code`() {
            expectExpansion {
                "#PassedCheck(function: half)"
            } expansion: {
                ""
            }
        }

        @Test func `a check in a file whose path has backslashes names it with slashes`() {
            let source: SourceFileSyntax = """
                @DatabaseCollation
                func order(_ left: String, _ right: String) -> Order.Comparison {
                  .equal
                }
                """
            let expansion = source.expand(
                macroSpecs: ["DatabaseCollation": MacroSpec(type: Plugin.Collation.self)],
                contextGenerator: { _ in
                    BasicMacroExpansionContext(
                        sourceFiles: [source: .init(moduleName: "Module", fullFilePath: #"D:\a\Order.swift"#)]
                    )
                },
                indentationWidth: .spaces(2)
            )
            #expect(expansion.description.contains(#"#sourceLocation(file: "D:/a/Order.swift", line: 1)"#))
        }

        @Test func `a check in a file without a known place names no place`() {
            let source: SourceFileSyntax = """
                @DatabaseCollation
                func order(_ left: String, _ right: String) -> Order.Comparison {
                  .equal
                }
                """
            let expansion = source.expand(
                macroSpecs: ["DatabaseCollation": MacroSpec(type: Plugin.Collation.self)],
                contextGenerator: { _ in BasicMacroExpansionContext() },
                indentationWidth: .spaces(2)
            )
            #expect(
                expansion.description == """

                    func order(_ left: String, _ right: String) -> Order.Comparison {
                      .equal
                    }

                    nonisolated var $order: __macro_local_5orderfMu_ {
                      #if DEBUG
                      #SQLiteIsolationCheck(collation: order)
                      #endif
                      return __macro_local_5orderfMu_()
                    }

                    nonisolated func __macro_local_5orderfMu0_(
                      _ arg0: String, _ arg1: String
                    ) -> Order.Comparison {
                      order(arg0, arg1)
                    }

                    nonisolated struct __macro_local_5orderfMu_: SQLite_SQL::SQLite.Collation {
                      public var name: Swift.String {
                        "order"
                      }
                      public init() {
                      }
                      public func compare(
                        _ lhs: Swift.RawSpan, _ rhs: Swift.RawSpan
                      ) -> Order::Order.Comparison {
                        lhs.withUnsafeBytes { lhs in
                          rhs.withUnsafeBytes { rhs in
                            return unsafe __macro_local_5orderfMu0_(Swift.String(decoding: lhs, as: Swift.UTF8.self), Swift.String(decoding: rhs, as: Swift.UTF8.self))
                          }
                        }
                      }
                    }
                    """
            )
        }
    }
#endif

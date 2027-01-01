#if SQL
    import SwiftSyntaxMacrosGenericTestSupport
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang)
    struct `Plugin.Function.Property Tests` {
        @Test func `a static property is called through a function beside it`() {
            expectExpansion {
                """
                enum Answer {
                  @DatabaseFunction("answer", isDeterministic: true)
                  @available(macOS 27, *) public static var known: Int {
                    get throws {
                      42
                    }
                  }
                }
                """
            } expansion: {
                #"""
                enum Answer {
                  @available(macOS 27, *) public static var known: Int {
                    get throws {
                      42
                    }
                  }

                  #if DEBUG
                  static func __macro_local_19knownIsolationProbefMu_() {
                  }
                  #endif

                  @available(macOS 27, *)
                  public static nonisolated var $known: __macro_local_5knownfMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(property: __macro_local_19knownIsolationProbefMu_)
                    #sourceLocation()
                    #endif
                    return __macro_local_5knownfMu_()
                  }

                  @available(macOS 27, *)
                  public static nonisolated func __macro_local_5knownfMu0_() throws -> Int {
                    try known
                  }

                  @available(macOS 27, *)
                  public nonisolated struct __macro_local_5knownfMu_: SQLite_SQL::SQLite.Function.Scalar, SQL::SQL.Query.Expression {
                    public typealias Input = ()
                    public typealias Output = Int
                    public typealias QueryValue = Output
                    public var name: Swift.String {
                      "answer"
                    }
                    public var argumentCount: Swift.Int? {
                      0
                    }
                    public var isDeterministic: Swift.Bool {
                      true
                    }
                    public init() {
                    }
                    public func invoke(
                      _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                      do {
                        return Int(
                          output: try __macro_local_5knownfMu0_()
                        )
                        .parameter
                      } catch {
                        throw ISO.`9075`.`2`.Value.Failure(error)
                      }
                    }
                    public var fragment: ISO.`9075`.`2`.Fragment {
                      "\(quote: self.name)()"
                    }
                  }
                }
                """#
            }
        }

        @Test func `a property of a value captures it, and its type is mapped`() {
            expectExpansion {
                """
                struct Answer {
                  @DatabaseFunction(as: Day.Text.self)
                  nonisolated var day: Day {
                    today
                  }
                }
                """
            } expansion: {
                #"""
                struct Answer {
                  nonisolated var day: Day {
                    today
                  }

                  #if DEBUG
                  nonisolated func __macro_local_17dayIsolationProbefMu_() {
                  }
                  #endif

                  nonisolated var $day: __macro_local_3dayfMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(property: __macro_local_17dayIsolationProbefMu_)
                    #sourceLocation()
                    #endif
                    return __macro_local_3dayfMu_(self)
                  }

                  nonisolated struct __macro_local_3dayfMu_: SQLite_SQL::SQLite.Function.Scalar, SQL::SQL.Query.Expression {
                    public typealias Input = ()
                    public typealias Output = Day.Text
                    public typealias QueryValue = Output
                    public var name: Swift.String {
                      "day"
                    }
                    public var argumentCount: Swift.Int? {
                      0
                    }
                    public var isDeterministic: Swift.Bool {
                      false
                    }
                    private let base: Answer
                    public init(_ base: Answer) {
                      self.base = base
                    }
                    public func invoke(
                      _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                      return Day.Text(
                        output: base.day
                      )
                      .parameter
                    }
                    public var fragment: ISO.`9075`.`2`.Fragment {
                      "\(quote: self.name)()"
                    }
                  }
                }
                """#
            }
        }

        @Test func `a property of an enum captures its value`() {
            expectExpansion {
                """
                enum Answer {
                  @DatabaseFunction
                  var day: Day {
                    today
                  }
                }
                """
            } expansion: {
                #"""
                enum Answer {
                  var day: Day {
                    today
                  }

                  #if DEBUG
                  func __macro_local_17dayIsolationProbefMu_() {
                  }
                  #endif

                  nonisolated var $day: __macro_local_3dayfMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(property: __macro_local_17dayIsolationProbefMu_)
                    #sourceLocation()
                    #endif
                    return __macro_local_3dayfMu_(self)
                  }

                  nonisolated struct __macro_local_3dayfMu_: SQLite_SQL::SQLite.Function.Scalar, SQL::SQL.Query.Expression {
                    public typealias Input = ()
                    public typealias Output = Day
                    public typealias QueryValue = Output
                    public var name: Swift.String {
                      "day"
                    }
                    public var argumentCount: Swift.Int? {
                      0
                    }
                    public var isDeterministic: Swift.Bool {
                      false
                    }
                    private let base: Answer
                    public init(_ base: Answer) {
                      self.base = base
                    }
                    public func invoke(
                      _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                      return Day(
                        output: base.day
                      )
                      .parameter
                    }
                    public var fragment: ISO.`9075`.`2`.Fragment {
                      "\(quote: self.name)()"
                    }
                  }
                }
                """#
            }
        }

        @Test func `a property of a class holds its object weakly`() {
            expectExpansion {
                """
                class Counter<Value> {
                  @DatabaseFunction
                  package var `count`: Int {
                    1
                  }
                }
                """
            } expansion: {
                #"""
                class Counter<Value> {
                  package var `count`: Int {
                    1
                  }

                  #if DEBUG
                  func __macro_local_19countIsolationProbefMu_() {
                  }
                  #endif

                  package nonisolated var $count: __macro_local_5countfMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(property: __macro_local_19countIsolationProbefMu_)
                    #sourceLocation()
                    #endif
                    return __macro_local_5countfMu_(self)
                  }

                  package nonisolated struct __macro_local_5countfMu_: SQLite_SQL::SQLite.Function.Scalar, SQL::SQL.Query.Expression {
                    public typealias Input = ()
                    public typealias Output = Int
                    public typealias QueryValue = Output
                    public var name: Swift.String {
                      "count"
                    }
                    public var argumentCount: Swift.Int? {
                      0
                    }
                    public var isDeterministic: Swift.Bool {
                      false
                    }
                    private weak var base: Counter<Value>?
                    public init(_ base: Counter<Value>) {
                      self.base = base
                    }
                    public func invoke(
                      _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                      do {
                        guard let base else {
                          throw SQLite_SQL::_DatabaseFunctionDeallocated(
                            """
                            Failed to invoke '`count`'; 'Counter<Value>' was deallocated
                            """
                          )
                        }
                        return Int(
                          output: base.`count`
                        )
                        .parameter
                      } catch {
                        throw ISO.`9075`.`2`.Value.Failure(error)
                      }
                    }
                    public var fragment: ISO.`9075`.`2`.Fragment {
                      "\(quote: self.name)()"
                    }
                  }
                }
                """#
            }
        }

        @Test func `a property in an extension is captured as a closure`() {
            expectExpansion {
                """
                extension Counter {
                  @DatabaseFunction
                  fileprivate var last: Int? {
                    set {
                    }
                    get throws(Failure) {
                      nil
                    }
                  }
                }
                """
            } expansion: {
                #"""
                extension Counter {
                  fileprivate var last: Int? {
                    set {
                    }
                    get throws(Failure) {
                      nil
                    }
                  }

                  #if DEBUG
                  func __macro_local_18lastIsolationProbefMu_() {
                  }
                  #endif

                  fileprivate nonisolated var $last: __macro_local_4lastfMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(property: __macro_local_18lastIsolationProbefMu_)
                    #sourceLocation()
                    #endif
                    return __macro_local_4lastfMu_ {
                      try last
                    }
                  }

                  fileprivate nonisolated struct __macro_local_4lastfMu_: SQLite_SQL::SQLite.Function.Scalar, SQL::SQL.Query.Expression {
                    public typealias Input = ()
                    public typealias Output = Int?
                    public typealias QueryValue = Output
                    public var name: Swift.String {
                      "last"
                    }
                    public var argumentCount: Swift.Int? {
                      0
                    }
                    public var isDeterministic: Swift.Bool {
                      false
                    }
                    public let body: () throws -> Int?
                    public init(_ body: @escaping () throws -> Int?) {
                      self.body = body
                    }
                    public func invoke(
                      _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                      do {
                        return Int?(
                          output: try self.body()
                        )
                        .parameter
                      } catch {
                        throw ISO.`9075`.`2`.Value.Failure(error)
                      }
                    }
                    public var fragment: ISO.`9075`.`2`.Fragment {
                      "\(quote: self.name)()"
                    }
                  }
                }
                """#
            }
        }

        @Test func `the access of a setter is not the access of the function`() {
            expectExpansion {
                """
                @DatabaseFunction
                internal private(set) var level: Int {
                  get {
                    1
                  }
                  set {
                  }
                }
                """
            } expansion: {
                #"""
                internal private(set) var level: Int {
                  get {
                    1
                  }
                  set {
                  }
                }

                #if DEBUG
                func __macro_local_19levelIsolationProbefMu_() {
                }
                #endif

                internal nonisolated var $level: __macro_local_5levelfMu_ {
                  #if DEBUG
                  #sourceLocation(file: "test.swift", line: 1)
                  #SQLiteIsolationCheck(property: __macro_local_19levelIsolationProbefMu_)
                  #sourceLocation()
                  #endif
                  return __macro_local_5levelfMu_()
                }

                internal nonisolated func __macro_local_5levelfMu0_() -> Int {
                  level
                }

                internal nonisolated struct __macro_local_5levelfMu_: SQLite_SQL::SQLite.Function.Scalar, SQL::SQL.Query.Expression {
                  public typealias Input = ()
                  public typealias Output = Int
                  public typealias QueryValue = Output
                  public var name: Swift.String {
                    "level"
                  }
                  public var argumentCount: Swift.Int? {
                    0
                  }
                  public var isDeterministic: Swift.Bool {
                    false
                  }
                  public init() {
                  }
                  public func invoke(
                    _ decoder: inout some SQL::SQL.Query.Decoder
                  ) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                    return Int(
                      output: __macro_local_5levelfMu0_()
                    )
                    .parameter
                  }
                  public var fragment: ISO.`9075`.`2`.Fragment {
                    "\(quote: self.name)()"
                  }
                }
                """#
            }
        }

        @Test func `an asynchronous property is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseFunction' properties cannot be asynchronous", line: 3, column: 7, fixIts: [FixItSpec(message: "Remove 'async'")])
                ],
                fixed: """
                    @DatabaseFunction
                    var day: Day {
                      get {
                        today
                      }
                    }
                    """
            ) {
                """
                @DatabaseFunction
                var day: Day {
                  get async {
                    today
                  }
                }
                """
            } expansion: {
                """
                var day: Day {
                  get async {
                    today
                  }
                }
                """
            }
        }

        @Test func `a mapping that is no type is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "Argument must be a type literal", line: 1, column: 23)
                ]
            ) {
                """
                @DatabaseFunction(as: Day)
                var day: Day {
                  today
                }
                """
            } expansion: {
                """
                var day: Day {
                  today
                }
                """
            }
        }

        @Test func `a mapping to another member is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "Argument must be a type literal", line: 1, column: 23)
                ]
            ) {
                """
                @DatabaseFunction(as: Day.Text)
                var day: Day {
                  today
                }
                """
            } expansion: {
                """
                var day: Day {
                  today
                }
                """
            }
        }

        @Test func `a mapping without a type is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "Argument must be a type literal", line: 1, column: 23)
                ]
            ) {
                """
                @DatabaseFunction(as: .self)
                var day: Day {
                  today
                }
                """
            } expansion: {
                """
                var day: Day {
                  today
                }
                """
            }
        }

        @Test func `an unknown argument is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "Unexpected argument: other", line: 1, column: 19)
                ]
            ) {
                """
                @DatabaseFunction(other: 1)
                var day: Day {
                  today
                }
                """
            } expansion: {
                """
                var day: Day {
                  today
                }
                """
            }
        }

        @Test func `a stored property is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseFunction' must be applied to a function or computed property", line: 1, column: 1)
                ]
            ) {
                """
                @DatabaseFunction
                var day: Day
                """
            } expansion: {
                """
                var day: Day
                """
            }
        }

        @Test func `a property without a type is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseFunction' must be applied to a function or computed property", line: 1, column: 1)
                ]
            ) {
                """
                @DatabaseFunction
                var day = 1
                """
            } expansion: {
                """
                var day = 1
                """
            }
        }

        @Test func `a property that is only set is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseFunction' must be applied to a function or computed property", line: 1, column: 1)
                ]
            ) {
                """
                @DatabaseFunction
                var day: Day {
                  set {
                  }
                }
                """
            } expansion: {
                """
                var day: Day {
                  set {
                  }
                }
                """
            }
        }

        @Test func `a property without a body is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseFunction' must be applied to a function or computed property", line: 1, column: 1)
                ]
            ) {
                """
                @DatabaseFunction
                var day: Day { get }
                """
            } expansion: {
                """
                var day: Day { get }
                """
            }
        }

        @Test func `a pattern of two names is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseFunction' must be applied to a function or computed property", line: 1, column: 1)
                ]
            ) {
                """
                @DatabaseFunction
                var (day, hour): (Day, Hour) {
                  now
                }
                """
            } expansion: {
                """
                var (day, hour): (Day, Hour) {
                  now
                }
                """
            }
        }
    }
#endif

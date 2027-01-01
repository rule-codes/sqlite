#if SQL
    import SwiftSyntaxMacrosGenericTestSupport
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang)
    struct `Plugin.Function Tests` {
        @Test func `a function takes its arguments by label, and nil as a default is the null of its type`() {
            expectExpansion {
                """
                @DatabaseFunction
                public func pad(_ text: String, to width: Int = 8, fill: String? = nil) -> String {
                  text
                }
                """
            } expansion: {
                #"""
                public func pad(_ text: String, to width: Int = 8, fill: String? = nil) -> String {
                  text
                }

                public nonisolated var $pad: __macro_local_3padfMu_ {
                  #if DEBUG
                  #sourceLocation(file: "test.swift", line: 1)
                  #SQLiteIsolationCheck(function: pad)
                  #sourceLocation()
                  #endif
                  return __macro_local_3padfMu_()
                }

                public nonisolated func __macro_local_3padfMu0_(_ arg0: String, _ arg1: Int, _ arg2: String?) -> String {
                  pad(arg0, to: arg1, fill: arg2)
                }

                public nonisolated struct __macro_local_3padfMu_: SQLite_SQL::SQLite.Function.Scalar {
                  public typealias Input = (String, Int, String?)
                  public typealias Output = String
                  public var name: Swift.String {
                    "pad"
                  }
                  public var argumentCount: Swift.Int? {
                    var argumentCount: Cardinal::Cardinal = 0
                    argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(String.self))
                    argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(Int.self))
                    argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(String?.self))
                    return Swift.Int(bitPattern: argumentCount)
                  }
                  public var isDeterministic: Swift.Bool {
                    false
                  }
                  public init() {
                  }
                  public func callAsFunction(_ text: some SQL::SQL.Query.Expression<String>, to width: some SQL::SQL.Query.Expression<Int> = 8, fill: some SQL::SQL.Query.Expression<String?> = String?.none) -> some SQL::SQL.Query.Expression<String> {
                    SQL::$_isSelecting.withValue(false) {
                      SQL::SQL.Expression(
                        "\(quote: self.name)(\(text), \(width), \(fill))"
                      )
                    }
                  }
                  public func invoke(
                    _ decoder: inout some SQL::SQL.Query.Decoder
                  ) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                    do {
                      let text = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(String.self))
                      let width = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(Int.self))
                      let fill = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(String?.self))
                      guard let text else {
                        throw InvalidInvocation()
                      }
                      guard let width else {
                        throw InvalidInvocation()
                      }
                      guard let fill else {
                        throw InvalidInvocation()
                      }
                      return String(
                        output: __macro_local_3padfMu0_(text, width, fill)
                      )
                      .parameter
                    } catch {
                      throw ISO.`9075`.`2`.Value.Failure(error)
                    }
                  }
                  private struct InvalidInvocation: Swift.Error {
                  }
                }
                """#
            }
        }

        @Test func `a function without arguments or result answers null, and its error fails the call`() {
            expectExpansion {
                """
                @DatabaseFunction
                func refresh() throws(Failure) {
                }
                """
            } expansion: {
                #"""
                func refresh() throws(Failure) {
                }

                nonisolated var $refresh: __macro_local_7refreshfMu_ {
                  #if DEBUG
                  #sourceLocation(file: "test.swift", line: 1)
                  #SQLiteIsolationCheck(function: refresh)
                  #sourceLocation()
                  #endif
                  return __macro_local_7refreshfMu_()
                }

                nonisolated func __macro_local_7refreshfMu0_() throws -> Swift.Void {
                  try refresh()
                }

                nonisolated struct __macro_local_7refreshfMu_: SQLite_SQL::SQLite.Function.Scalar {
                  public typealias Input = ()
                  public typealias Output = Swift.Void
                  public var name: Swift.String {
                    "refresh"
                  }
                  public var argumentCount: Swift.Int? {
                    0
                  }
                  public var isDeterministic: Swift.Bool {
                    false
                  }
                  public init() {
                  }
                  public func callAsFunction() -> some SQL::SQL.Query.Expression<Swift.Void> {
                    SQL::$_isSelecting.withValue(false) {
                      SQL::SQL.Expression(
                        "\(quote: self.name)()"
                      )
                    }
                  }
                  public func invoke(
                    _ decoder: inout some SQL::SQL.Query.Decoder
                  ) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                    do {
                      try __macro_local_7refreshfMu0_()
                      return .null
                    } catch {
                      return .invalid(ISO.`9075`.`2`.Value.Failure(error))
                    }
                  }
                }
                """#
            }
        }

        @Test func `a method captures its value, and the arguments name it and map its types`() {
            expectExpansion {
                """
                struct Pair<Left, Right> {
                  @DatabaseFunction("join", as: ((Left.Text, Swift.Int) -> Right.Text).self, isDeterministic: true)
                  func joined(_ left: Left, at place: Int) throws -> Right {
                    right
                  }
                }
                """
            } expansion: {
                #"""
                struct Pair<Left, Right> {
                  func joined(_ left: Left, at place: Int) throws -> Right {
                    right
                  }

                  nonisolated var $joined: __macro_local_6joinedfMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(function: joined)
                    #sourceLocation()
                    #endif
                    return __macro_local_6joinedfMu_(self)
                  }

                  nonisolated struct __macro_local_6joinedfMu_: SQLite_SQL::SQLite.Function.Scalar {
                    public typealias Input = (Left.Text, Swift.Int)
                    public typealias Output = Right.Text
                    public var name: Swift.String {
                      "join"
                    }
                    public var argumentCount: Swift.Int? {
                      var argumentCount: Cardinal::Cardinal = 0
                      argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(Left.Text.self))
                      argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(Swift.Int.self))
                      return Swift.Int(bitPattern: argumentCount)
                    }
                    public var isDeterministic: Swift.Bool {
                      true
                    }
                    private let base: Pair<Left, Right>
                    public init(_ base: Pair<Left, Right>) {
                      self.base = base
                    }
                    public func callAsFunction(_ left: some SQL::SQL.Query.Expression<Left.Text>, at place: some SQL::SQL.Query.Expression<Swift.Int>) -> some SQL::SQL.Query.Expression<Right.Text> {
                      SQL::$_isSelecting.withValue(false) {
                        SQL::SQL.Expression(
                          "\(quote: self.name)(\(left), \(place))"
                        )
                      }
                    }
                    public func invoke(
                      _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                      do {
                        let left = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(Left.Text.self))
                        let place = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(Swift.Int.self))
                        guard let left else {
                          throw InvalidInvocation()
                        }
                        guard let place else {
                          throw InvalidInvocation()
                        }
                        do {
                          return Right.Text(
                            output: try base.joined(left, at: place)
                          )
                          .parameter
                        } catch {
                          return .invalid(ISO.`9075`.`2`.Value.Failure(error))
                        }
                      } catch {
                        throw ISO.`9075`.`2`.Value.Failure(error)
                      }
                    }
                    private struct InvalidInvocation: Swift.Error {
                    }
                  }
                }
                """#
            }
        }

        @Test func `a method of a class holds its object weakly`() {
            expectExpansion {
                """
                final class Counter {
                  @DatabaseFunction
                  private func `repeat`(count: Int) -> Int {
                    count
                  }
                }
                """
            } expansion: {
                #"""
                final class Counter {
                  private func `repeat`(count: Int) -> Int {
                    count
                  }

                  private nonisolated var $repeat: __macro_local_6repeatfMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(function: `repeat`)
                    #sourceLocation()
                    #endif
                    return __macro_local_6repeatfMu_(self)
                  }

                  private nonisolated struct __macro_local_6repeatfMu_: SQLite_SQL::SQLite.Function.Scalar {
                    public typealias Input = Int
                    public typealias Output = Int
                    public var name: Swift.String {
                      "repeat"
                    }
                    public var argumentCount: Swift.Int? {
                      var argumentCount: Cardinal::Cardinal = 0
                      argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(Int.self))
                      return Swift.Int(bitPattern: argumentCount)
                    }
                    public var isDeterministic: Swift.Bool {
                      false
                    }
                    private weak var base: Counter?
                    public init(_ base: Counter) {
                      self.base = base
                    }
                    public func callAsFunction(count: some SQL::SQL.Query.Expression<Int>) -> some SQL::SQL.Query.Expression<Int> {
                      SQL::$_isSelecting.withValue(false) {
                        SQL::SQL.Expression(
                          "\(quote: self.name)(\(count))"
                        )
                      }
                    }
                    public func invoke(
                      _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                      do {
                        let count = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(Int.self))
                        guard let count else {
                          throw InvalidInvocation()
                        }
                        guard let base else {
                          return .invalid(
                            ISO.`9075`.`2`.Value.Failure(
                              SQLite_SQL::_DatabaseFunctionDeallocated(
                                """
                                Failed to invoke '`repeat`'; 'Counter' was deallocated
                                """
                              )
                            )
                          )
                        }
                        return Int(
                          output: base.`repeat`(count: count)
                        )
                        .parameter
                      } catch {
                        throw ISO.`9075`.`2`.Value.Failure(error)
                      }
                    }
                    private struct InvalidInvocation: Swift.Error {
                    }
                  }
                }
                """#
            }
        }

        @Test func `a method in an extension is captured as a closure`() {
            expectExpansion {
                """
                extension Counter {
                  @DatabaseFunction
                  func next(after value: Int) throws -> Int {
                    value + 1
                  }
                }
                """
            } expansion: {
                #"""
                extension Counter {
                  func next(after value: Int) throws -> Int {
                    value + 1
                  }

                  nonisolated var $next: __macro_local_4nextfMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(function: next)
                    #sourceLocation()
                    #endif
                    return __macro_local_4nextfMu_(next)
                  }

                  nonisolated struct __macro_local_4nextfMu_: SQLite_SQL::SQLite.Function.Scalar {
                    public typealias Input = Int
                    public typealias Output = Int
                    public var name: Swift.String {
                      "next"
                    }
                    public var argumentCount: Swift.Int? {
                      var argumentCount: Cardinal::Cardinal = 0
                      argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(Int.self))
                      return Swift.Int(bitPattern: argumentCount)
                    }
                    public var isDeterministic: Swift.Bool {
                      false
                    }
                    public let body: (Int) throws -> Int
                    public init(_ body: @escaping (Int) throws -> Int) {
                      self.body = body
                    }
                    public func callAsFunction(after value: some SQL::SQL.Query.Expression<Int>) -> some SQL::SQL.Query.Expression<Int> {
                      SQL::$_isSelecting.withValue(false) {
                        SQL::SQL.Expression(
                          "\(quote: self.name)(\(value))"
                        )
                      }
                    }
                    public func invoke(
                      _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                      do {
                        let value = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(Int.self))
                        guard let value else {
                          throw InvalidInvocation()
                        }
                        do {
                          return Int(
                            output: try self.body(value)
                          )
                          .parameter
                        } catch {
                          return .invalid(ISO.`9075`.`2`.Value.Failure(error))
                        }
                      } catch {
                        throw ISO.`9075`.`2`.Value.Failure(error)
                      }
                    }
                    private struct InvalidInvocation: Swift.Error {
                    }
                  }
                }
                """#
            }
        }

        @Test func `a method in an extension that cannot throw is captured as it is`() {
            expectExpansion {
                """
                extension Counter {
                  @DatabaseFunction
                  func next(after value: Int) -> Int {
                    value + 1
                  }
                }
                """
            } expansion: {
                #"""
                extension Counter {
                  func next(after value: Int) -> Int {
                    value + 1
                  }

                  nonisolated var $next: __macro_local_4nextfMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(function: next)
                    #sourceLocation()
                    #endif
                    return __macro_local_4nextfMu_(next)
                  }

                  nonisolated struct __macro_local_4nextfMu_: SQLite_SQL::SQLite.Function.Scalar {
                    public typealias Input = Int
                    public typealias Output = Int
                    public var name: Swift.String {
                      "next"
                    }
                    public var argumentCount: Swift.Int? {
                      var argumentCount: Cardinal::Cardinal = 0
                      argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(Int.self))
                      return Swift.Int(bitPattern: argumentCount)
                    }
                    public var isDeterministic: Swift.Bool {
                      false
                    }
                    public let body: (Int) -> Int
                    public init(_ body: @escaping (Int) -> Int) {
                      self.body = body
                    }
                    public func callAsFunction(after value: some SQL::SQL.Query.Expression<Int>) -> some SQL::SQL.Query.Expression<Int> {
                      SQL::$_isSelecting.withValue(false) {
                        SQL::SQL.Expression(
                          "\(quote: self.name)(\(value))"
                        )
                      }
                    }
                    public func invoke(
                      _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                      do {
                        let value = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(Int.self))
                        guard let value else {
                          throw InvalidInvocation()
                        }
                        return Int(
                          output: self.body(value)
                        )
                        .parameter
                      } catch {
                        throw ISO.`9075`.`2`.Value.Failure(error)
                      }
                    }
                    private struct InvalidInvocation: Swift.Error {
                    }
                  }
                }
                """#
            }
        }

        @Test func `an aggregate function takes one column for a sequence of one type`() {
            expectExpansion {
                """
                @DatabaseFunction(isDeterministic: false)
                func total(_ values: some Sequence<Int>) -> Int {
                  0
                }
                """
            } expansion: {
                """
                func total(_ values: some Sequence<Int>) -> Int {
                  0
                }

                #if DEBUG
                func __macro_local_19totalIsolationProbefMu_() {
                }
                #endif

                nonisolated var $total: __macro_local_5totalfMu_ {
                  #if DEBUG
                  #sourceLocation(file: "test.swift", line: 1)
                  #SQLiteIsolationCheck(function: __macro_local_19totalIsolationProbefMu_)
                  #sourceLocation()
                  #endif
                  return __macro_local_5totalfMu_()
                }

                nonisolated func __macro_local_5totalfMu0_(_ arg0: some Sequence<Int>) -> Int {
                  total(arg0)
                }

                nonisolated struct __macro_local_5totalfMu_: SQLite_SQL::SQLite.Function.Aggregate {
                  public typealias Input = Int
                  public typealias Output = Int
                  public var name: Swift.String {
                    "total"
                  }
                  public var argumentCount: Swift.Int? {
                    var argumentCount: Cardinal::Cardinal = 0
                    argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(Int.self))
                    return Swift.Int(bitPattern: argumentCount)
                  }
                  public var isDeterministic: Swift.Bool {
                    false
                  }
                  public init() {
                  }
                  public func callAsFunction(_ values: some SQL::SQL.Query.Expression<Int>, order: (some SQL::SQL.Query.Expression)? = Swift.Bool?.none, filter: (some SQL::SQL.Query.Expression<Swift.Bool>)? = Swift.Bool?.none) -> some SQL::SQL.Query.Expression<Int> {
                    SQL::$_isSelecting.withValue(false) {
                      SQL::SQL.Query.Aggregate(
                        self.name, values, order: order, filter: filter
                      )
                    }
                  }
                  public func step(
                    _ decoder: inout some SQL::SQL.Query.Decoder
                  ) throws(ISO.`9075`.`2`.Value.Failure) -> Int {
                    do {
                      let values = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(Int.self))
                      guard let values else {
                        throw InvalidInvocation()
                      }
                      return values
                    } catch {
                      throw ISO.`9075`.`2`.Value.Failure(error)
                    }
                  }
                  public func invoke(_ arguments: some Sequence<Int>) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                    return Int(
                      output: __macro_local_5totalfMu0_(arguments)
                    )
                    .parameter
                  }
                  private struct InvalidInvocation: Swift.Error {
                  }
                }
                """
            }
        }

        @Test func `an aggregate function takes a column for each element of the tuple`() {
            expectExpansion {
                """
                enum Statistics {
                  @DatabaseFunction
                  nonisolated static func summary(of rows: some Swift.Sequence<(Int, name: String, at place: Double)>) throws -> String {
                    ""
                  }
                }
                """
            } expansion: {
                """
                enum Statistics {
                  nonisolated static func summary(of rows: some Swift.Sequence<(Int, name: String, at place: Double)>) throws -> String {
                    ""
                  }

                  #if DEBUG
                  nonisolated static func __macro_local_21summaryIsolationProbefMu_() {
                  }
                  #endif

                  static nonisolated var $summary: __macro_local_7summaryfMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(function: __macro_local_21summaryIsolationProbefMu_)
                    #sourceLocation()
                    #endif
                    return __macro_local_7summaryfMu_()
                  }

                  static nonisolated func __macro_local_7summaryfMu0_(_ arg0: some Swift.Sequence<(Int, name: String, at place: Double)>) throws -> String {
                    try summary(of: arg0)
                  }

                  nonisolated struct __macro_local_7summaryfMu_: SQLite_SQL::SQLite.Function.Aggregate {
                    public typealias Input = (Int, name: String, at place: Double)
                    public typealias Output = String
                    public var name: Swift.String {
                      "summary"
                    }
                    public var argumentCount: Swift.Int? {
                      var argumentCount: Cardinal::Cardinal = 0
                      argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(Int.self))
                      argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(String.self))
                      argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(Double.self))
                      return Swift.Int(bitPattern: argumentCount)
                    }
                    public var isDeterministic: Swift.Bool {
                      false
                    }
                    public init() {
                    }
                    public func callAsFunction(_ p0: some SQL::SQL.Query.Expression<Int>, name: some SQL::SQL.Query.Expression<String>, at place: some SQL::SQL.Query.Expression<Double>, order: (some SQL::SQL.Query.Expression)? = Swift.Bool?.none, filter: (some SQL::SQL.Query.Expression<Swift.Bool>)? = Swift.Bool?.none) -> some SQL::SQL.Query.Expression<String> {
                      SQL::$_isSelecting.withValue(false) {
                        SQL::SQL.Query.Aggregate(
                          self.name, p0, name, place, order: order, filter: filter
                        )
                      }
                    }
                    public func step(
                      _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> (Int, name: String, at place: Double) {
                      do {
                        let p0 = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(Int.self))
                        let name = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(String.self))
                        let place = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(Double.self))
                        guard let p0 else {
                          throw InvalidInvocation()
                        }
                        guard let name else {
                          throw InvalidInvocation()
                        }
                        guard let place else {
                          throw InvalidInvocation()
                        }
                        return (p0, name, place)
                      } catch {
                        throw ISO.`9075`.`2`.Value.Failure(error)
                      }
                    }
                    public func invoke(_ arguments: some Swift.Sequence<(Int, name: String, at place: Double)>) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                      do {
                        return String(
                          output: try __macro_local_7summaryfMu0_(arguments)
                        )
                        .parameter
                      } catch {
                        return .invalid(ISO.`9075`.`2`.Value.Failure(error))
                      }
                    }
                    private struct InvalidInvocation: Swift.Error {
                    }
                  }
                }
                """
            }
        }

        @Test func `an aggregate method of a class maps its columns and holds its object weakly`() {
            expectExpansion {
                """
                class Report {
                  @DatabaseFunction(as: ((any Sequence<(Day.Text, Swift.Int)>) -> Report.Text).self)
                  func lines(rows: some Sequence<(day: Day, count: Int)>) -> Report {
                    self
                  }
                }
                """
            } expansion: {
                #"""
                class Report {
                  func lines(rows: some Sequence<(day: Day, count: Int)>) -> Report {
                    self
                  }

                  #if DEBUG
                  func __macro_local_19linesIsolationProbefMu_() {
                  }
                  #endif

                  nonisolated var $lines: __macro_local_5linesfMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(function: __macro_local_19linesIsolationProbefMu_)
                    #sourceLocation()
                    #endif
                    return __macro_local_5linesfMu_(self)
                  }

                  nonisolated struct __macro_local_5linesfMu_: SQLite_SQL::SQLite.Function.Aggregate {
                    public typealias Input = (Day.Text, Swift.Int)
                    public typealias Output = Report.Text
                    public var name: Swift.String {
                      "lines"
                    }
                    public var argumentCount: Swift.Int? {
                      var argumentCount: Cardinal::Cardinal = 0
                      argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(Day.Text.self))
                      argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(Swift.Int.self))
                      return Swift.Int(bitPattern: argumentCount)
                    }
                    public var isDeterministic: Swift.Bool {
                      false
                    }
                    private weak var base: Report?
                    public init(_ base: Report) {
                      self.base = base
                    }
                    public func callAsFunction(day: some SQL::SQL.Query.Expression<Day.Text>, count: some SQL::SQL.Query.Expression<Swift.Int>, order: (some SQL::SQL.Query.Expression)? = Swift.Bool?.none, filter: (some SQL::SQL.Query.Expression<Swift.Bool>)? = Swift.Bool?.none) -> some SQL::SQL.Query.Expression<Report.Text> {
                      SQL::$_isSelecting.withValue(false) {
                        SQL::SQL.Query.Aggregate(
                          self.name, day, count, order: order, filter: filter
                        )
                      }
                    }
                    public func step(
                      _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> (day: Day, count: Int) {
                      do {
                        let day = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(Day.Text.self))
                        let count = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(Swift.Int.self))
                        guard let day else {
                          throw InvalidInvocation()
                        }
                        guard let count else {
                          throw InvalidInvocation()
                        }
                        return (day, count)
                      } catch {
                        throw ISO.`9075`.`2`.Value.Failure(error)
                      }
                    }
                    public func invoke(_ arguments: some Sequence<(day: Day, count: Int)>) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                      guard let base else {
                        return .invalid(
                          ISO.`9075`.`2`.Value.Failure(
                            SQLite_SQL::_DatabaseFunctionDeallocated(
                              """
                              Failed to invoke 'lines'; 'Report' was deallocated
                              """
                            )
                          )
                        )
                      }
                      return Report.Text(
                        output: base.lines(rows: arguments)
                      )
                      .parameter
                    }
                    private struct InvalidInvocation: Swift.Error {
                    }
                  }
                }
                """#
            }
        }

        @Test func `an aggregate method in an extension is captured as a closure over any sequence`() {
            expectExpansion {
                """
                extension Report {
                  @DatabaseFunction
                  func log(entries lines: some Sequence<String>) throws {
                  }
                }
                """
            } expansion: {
                """
                extension Report {
                  func log(entries lines: some Sequence<String>) throws {
                  }

                  #if DEBUG
                  func __macro_local_17logIsolationProbefMu_() {
                  }
                  #endif

                  nonisolated var $log: __macro_local_3logfMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(function: __macro_local_17logIsolationProbefMu_)
                    #sourceLocation()
                    #endif
                    return __macro_local_3logfMu_ {
                      try log(entries: $0)
                    }
                  }

                  nonisolated struct __macro_local_3logfMu_: SQLite_SQL::SQLite.Function.Aggregate {
                    public typealias Input = String
                    public typealias Output = Swift.Void
                    public var name: Swift.String {
                      "log"
                    }
                    public var argumentCount: Swift.Int? {
                      var argumentCount: Cardinal::Cardinal = 0
                      argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(String.self))
                      return Swift.Int(bitPattern: argumentCount)
                    }
                    public var isDeterministic: Swift.Bool {
                      false
                    }
                    public let body: (_ lines: any Sequence<String>) throws -> Swift.Void
                    public init(_ body: @escaping (_ lines: any Sequence<String>) throws -> Swift.Void) {
                      self.body = body
                    }
                    public func callAsFunction(entries lines: some SQL::SQL.Query.Expression<String>, order: (some SQL::SQL.Query.Expression)? = Swift.Bool?.none, filter: (some SQL::SQL.Query.Expression<Swift.Bool>)? = Swift.Bool?.none) -> some SQL::SQL.Query.Expression<Swift.Void> {
                      SQL::$_isSelecting.withValue(false) {
                        SQL::SQL.Query.Aggregate(
                          self.name, lines, order: order, filter: filter
                        )
                      }
                    }
                    public func step(
                      _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> String {
                      do {
                        let lines = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(String.self))
                        guard let lines else {
                          throw InvalidInvocation()
                        }
                        return lines
                      } catch {
                        throw ISO.`9075`.`2`.Value.Failure(error)
                      }
                    }
                    public func invoke(_ arguments: some Sequence<String>) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                      do {
                        try self.body(arguments)
                        return .null
                      } catch {
                        return .invalid(ISO.`9075`.`2`.Value.Failure(error))
                      }
                    }
                    private struct InvalidInvocation: Swift.Error {
                    }
                  }
                }
                """
            }
        }

        @Test func `an aggregate method maps its one column`() {
            expectExpansion {
                """
                struct Report {
                  @DatabaseFunction(as: ((any Swift.Sequence<Day.Text>) -> Swift.Int).self)
                  func days(_ days: some Sequence<Day>) -> Int {
                    0
                  }
                }
                """
            } expansion: {
                """
                struct Report {
                  func days(_ days: some Sequence<Day>) -> Int {
                    0
                  }

                  #if DEBUG
                  func __macro_local_18daysIsolationProbefMu_() {
                  }
                  #endif

                  nonisolated var $days: __macro_local_4daysfMu_ {
                    #if DEBUG
                    #sourceLocation(file: "test.swift", line: 2)
                    #SQLiteIsolationCheck(function: __macro_local_18daysIsolationProbefMu_)
                    #sourceLocation()
                    #endif
                    return __macro_local_4daysfMu_(self)
                  }

                  nonisolated struct __macro_local_4daysfMu_: SQLite_SQL::SQLite.Function.Aggregate {
                    public typealias Input = Day.Text
                    public typealias Output = Swift.Int
                    public var name: Swift.String {
                      "days"
                    }
                    public var argumentCount: Swift.Int? {
                      var argumentCount: Cardinal::Cardinal = 0
                      argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(Day.Text.self))
                      return Swift.Int(bitPattern: argumentCount)
                    }
                    public var isDeterministic: Swift.Bool {
                      false
                    }
                    private let base: Report
                    public init(_ base: Report) {
                      self.base = base
                    }
                    public func callAsFunction(_ days: some SQL::SQL.Query.Expression<Day.Text>, order: (some SQL::SQL.Query.Expression)? = Swift.Bool?.none, filter: (some SQL::SQL.Query.Expression<Swift.Bool>)? = Swift.Bool?.none) -> some SQL::SQL.Query.Expression<Swift.Int> {
                      SQL::$_isSelecting.withValue(false) {
                        SQL::SQL.Query.Aggregate(
                          self.name, days, order: order, filter: filter
                        )
                      }
                    }
                    public func step(
                      _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> Day {
                      do {
                        let days = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(Day.Text.self))
                        guard let days else {
                          throw InvalidInvocation()
                        }
                        return days
                      } catch {
                        throw ISO.`9075`.`2`.Value.Failure(error)
                      }
                    }
                    public func invoke(_ arguments: some Sequence<Day>) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                      return Swift.Int(
                        output: base.days(arguments)
                      )
                      .parameter
                    }
                    private struct InvalidInvocation: Swift.Error {
                    }
                  }
                }
                """
            }
        }

        @Test func `an aggregate function over empty rows takes no column`() {
            expectExpansion {
                """
                @DatabaseFunction
                func rows(_ rows: some Sequence<()>) -> Int {
                  0
                }
                """
            } expansion: {
                """
                func rows(_ rows: some Sequence<()>) -> Int {
                  0
                }

                #if DEBUG
                func __macro_local_18rowsIsolationProbefMu_() {
                }
                #endif

                nonisolated var $rows: __macro_local_4rowsfMu_ {
                  #if DEBUG
                  #sourceLocation(file: "test.swift", line: 1)
                  #SQLiteIsolationCheck(function: __macro_local_18rowsIsolationProbefMu_)
                  #sourceLocation()
                  #endif
                  return __macro_local_4rowsfMu_()
                }

                nonisolated func __macro_local_4rowsfMu0_(_ arg0: some Sequence<()>) -> Int {
                  rows(arg0)
                }

                nonisolated struct __macro_local_4rowsfMu_: SQLite_SQL::SQLite.Function.Aggregate {
                  public typealias Input = ()
                  public typealias Output = Int
                  public var name: Swift.String {
                    "rows"
                  }
                  public var argumentCount: Swift.Int? {
                    0
                  }
                  public var isDeterministic: Swift.Bool {
                    false
                  }
                  public init() {
                  }
                  public func callAsFunction(order: (some SQL::SQL.Query.Expression)? = Swift.Bool?.none, filter: (some SQL::SQL.Query.Expression<Swift.Bool>)? = Swift.Bool?.none) -> some SQL::SQL.Query.Expression<Int> {
                    SQL::$_isSelecting.withValue(false) {
                      SQL::SQL.Query.Aggregate(
                        self.name, order: order, filter: filter
                      )
                    }
                  }
                  public func step(
                    _ decoder: inout some SQL::SQL.Query.Decoder
                  ) throws(ISO.`9075`.`2`.Value.Failure) -> () {

                  }
                  public func invoke(_ arguments: some Sequence<()>) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                    return Int(
                      output: __macro_local_4rowsfMu0_(arguments)
                    )
                    .parameter
                  }
                }
                """
            }
        }

        @Test func `a mapping to a sequence of a number maps no column`() {
            expectExpansion {
                """
                @DatabaseFunction(as: ((any Sequence<3>) -> Int).self)
                func odd(_ values: some Sequence<Int>) -> Int {
                  0
                }
                """
            } expansion: {
                """
                func odd(_ values: some Sequence<Int>) -> Int {
                  0
                }

                #if DEBUG
                func __macro_local_17oddIsolationProbefMu_() {
                }
                #endif

                nonisolated var $odd: __macro_local_3oddfMu_ {
                  #if DEBUG
                  #sourceLocation(file: "test.swift", line: 1)
                  #SQLiteIsolationCheck(function: __macro_local_17oddIsolationProbefMu_)
                  #sourceLocation()
                  #endif
                  return __macro_local_3oddfMu_()
                }

                nonisolated func __macro_local_3oddfMu0_(_ arg0: some Sequence<Int>) -> Int {
                  odd(arg0)
                }

                nonisolated struct __macro_local_3oddfMu_: SQLite_SQL::SQLite.Function.Aggregate {
                  public typealias Input = Int
                  public typealias Output = Int
                  public var name: Swift.String {
                    "odd"
                  }
                  public var argumentCount: Swift.Int? {
                    var argumentCount: Cardinal::Cardinal = 0
                    argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(Int.self))
                    return Swift.Int(bitPattern: argumentCount)
                  }
                  public var isDeterministic: Swift.Bool {
                    false
                  }
                  public init() {
                  }
                  public func callAsFunction(_ values: some SQL::SQL.Query.Expression<Int>, order: (some SQL::SQL.Query.Expression)? = Swift.Bool?.none, filter: (some SQL::SQL.Query.Expression<Swift.Bool>)? = Swift.Bool?.none) -> some SQL::SQL.Query.Expression<Int> {
                    SQL::$_isSelecting.withValue(false) {
                      SQL::SQL.Query.Aggregate(
                        self.name, values, order: order, filter: filter
                      )
                    }
                  }
                  public func step(
                    _ decoder: inout some SQL::SQL.Query.Decoder
                  ) throws(ISO.`9075`.`2`.Value.Failure) -> Int {
                    do {
                      let values = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(Int.self))
                      guard let values else {
                        throw InvalidInvocation()
                      }
                      return values
                    } catch {
                      throw ISO.`9075`.`2`.Value.Failure(error)
                    }
                  }
                  public func invoke(_ arguments: some Sequence<Int>) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                    return Int(
                      output: __macro_local_3oddfMu0_(arguments)
                    )
                    .parameter
                  }
                  private struct InvalidInvocation: Swift.Error {
                  }
                }
                """
            }
        }

        @Test func `an asynchronous function is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseFunction' functions cannot be asynchronous", line: 2, column: 13, fixIts: [FixItSpec(message: "Remove 'async'")])
                ],
                fixed: """
                    @DatabaseFunction
                    func half() -> Int {
                      1
                    }
                    """
            ) {
                """
                @DatabaseFunction
                func half() async -> Int {
                  1
                }
                """
            } expansion: {
                """
                func half() async -> Int {
                  1
                }
                """
            }
        }

        @Test func `a type is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseFunction' must be applied to a function or computed property", line: 1, column: 1)
                ]
            ) {
                """
                @DatabaseFunction
                struct Half {
                }
                """
            } expansion: {
                """
                struct Half {
                }
                """
            }
        }

        @Test func `a variadic argument is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "Variadic arguments are not supported", line: 2, column: 24)
                ]
            ) {
                """
                @DatabaseFunction
                func half(_ values: Int...) -> Int {
                  1
                }
                """
            } expansion: {
                """
                func half(_ values: Int...) -> Int {
                  1
                }
                """
            }
        }

        @Test func `a name that is computed is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "Argument must be a non-empty string literal", line: 1, column: 19)
                ]
            ) {
                """
                @DatabaseFunction(name)
                func half(_ value: Int) -> Int {
                  value
                }
                """
            } expansion: {
                """
                func half(_ value: Int) -> Int {
                  value
                }
                """
            }
        }

        @Test func `a name with an interpolation is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "Argument must be a non-empty string literal", line: 1, column: 19)
                ]
            ) {
                #"""
                @DatabaseFunction("a\(b)")
                func half(_ value: Int) -> Int {
                  value
                }
                """#
            } expansion: {
                """
                func half(_ value: Int) -> Int {
                  value
                }
                """
            }
        }

        @Test func `a determinism that is computed is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "Argument must be a boolean literal", line: 1, column: 36)
                ]
            ) {
                """
                @DatabaseFunction(isDeterministic: flag)
                func half(_ value: Int) -> Int {
                  value
                }
                """
            } expansion: {
                """
                func half(_ value: Int) -> Int {
                  value
                }
                """
            }
        }

        @Test func `an unknown argument is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "Unexpected argument: other", line: 1, column: 27)
                ]
            ) {
                """
                @DatabaseFunction("half", other: 1)
                func half(_ value: Int) -> Int {
                  value
                }
                """
            } expansion: {
                """
                func half(_ value: Int) -> Int {
                  value
                }
                """
            }
        }

        @Test func `a mapping that is no function is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "Argument must be a function type literal mapping to this function", line: 1, column: 23)
                ]
            ) {
                """
                @DatabaseFunction(as: Int.self)
                func half(_ value: Int) -> Int {
                  value
                }
                """
            } expansion: {
                """
                func half(_ value: Int) -> Int {
                  value
                }
                """
            }
        }

        @Test func `a mapping in parentheses that is no function is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "Argument must be a function type literal mapping to this function", line: 1, column: 23)
                ]
            ) {
                """
                @DatabaseFunction(as: (Int).self)
                func half(_ value: Int) -> Int {
                  value
                }
                """
            } expansion: {
                """
                func half(_ value: Int) -> Int {
                  value
                }
                """
            }
        }

        @Test func `a mapping to a tuple of types is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "Argument must be a function type literal mapping to this function", line: 1, column: 23)
                ]
            ) {
                """
                @DatabaseFunction(as: ((Int) -> Int, Int).self)
                func half(_ value: Int) -> Int {
                  value
                }
                """
            } expansion: {
                """
                func half(_ value: Int) -> Int {
                  value
                }
                """
            }
        }

        @Test func `a mapping with another number of arguments is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "Argument must be a function type literal mapping to this function", line: 1, column: 23)
                ]
            ) {
                """
                @DatabaseFunction(as: ((Int, Int) -> Int).self)
                func half(_ value: Int) -> Int {
                  value
                }
                """
            } expansion: {
                """
                func half(_ value: Int) -> Int {
                  value
                }
                """
            }
        }

        @Test func `a sequence of a number is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(
                        message: "Argument must be of one type, or the only argument and 'some Sequence' of one type",
                        line: 2,
                        column: 22
                    )
                ]
            ) {
                """
                @DatabaseFunction
                func total(_ values: some Sequence<3>) -> Int {
                  0
                }
                """
            } expansion: {
                """
                func total(_ values: some Sequence<3>) -> Int {
                  0
                }
                """
            }
        }

        @Test func `any sequence is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(
                        message: "Argument must be of one type, or the only argument and 'some Sequence' of one type",
                        line: 2,
                        column: 22
                    )
                ]
            ) {
                """
                @DatabaseFunction
                func total(_ values: any Sequence<Int>) -> Int {
                  0
                }
                """
            } expansion: {
                """
                func total(_ values: any Sequence<Int>) -> Int {
                  0
                }
                """
            }
        }

        @Test func `another module's sequence is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(
                        message: "Argument must be of one type, or the only argument and 'some Sequence' of one type",
                        line: 2,
                        column: 22
                    )
                ]
            ) {
                """
                @DatabaseFunction
                func total(_ values: some Other.Sequence<Int>) -> Int {
                  0
                }
                """
            } expansion: {
                """
                func total(_ values: some Other.Sequence<Int>) -> Int {
                  0
                }
                """
            }
        }

        @Test func `a sequence of no stated type is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(
                        message: "Argument must be of one type, or the only argument and 'some Sequence' of one type",
                        line: 2,
                        column: 22
                    )
                ]
            ) {
                """
                @DatabaseFunction
                func total(_ values: some Sequence) -> Int {
                  0
                }
                """
            } expansion: {
                """
                func total(_ values: some Sequence) -> Int {
                  0
                }
                """
            }
        }

        @Test func `a sequence beside another argument is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(
                        message: "Argument must be of one type, or the only argument and 'some Sequence' of one type",
                        line: 2,
                        column: 22
                    )
                ]
            ) {
                """
                @DatabaseFunction
                func total(_ values: some Sequence<Int>, _ more: Int) -> Int {
                  0
                }
                """
            } expansion: {
                """
                func total(_ values: some Sequence<Int>, _ more: Int) -> Int {
                  0
                }
                """
            }
        }
    }
#endif

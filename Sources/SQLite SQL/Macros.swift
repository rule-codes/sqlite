public import SQL

@attached(peer, names: overloaded, prefixed(`$`))
public macro DatabaseCollation(_ name: String = "") =
    #externalMacro(
        module: "SQLite_Macros_Implementation",
        type: "DatabaseCollationMacro"
    )

@attached(peer, names: overloaded, prefixed(`$`))
public macro DatabaseFunction(
    _ name: String = "",
    isDeterministic: Bool = false
) =
    #externalMacro(
        module: "SQLite_Macros_Implementation",
        type: "DatabaseFunctionMacro"
    )

@attached(peer, names: overloaded, prefixed(`$`))
public macro DatabaseFunction<each T: SQL.QueryRepresentable & SQL.QueryExpression, R: SQL.QueryBindable>(
    _ name: String = "",
    as representableFunctionType: ((repeat each T) -> R).Type,
    isDeterministic: Bool = false
) =
    #externalMacro(
        module: "SQLite_Macros_Implementation",
        type: "DatabaseFunctionMacro"
    )

@attached(peer, names: overloaded, prefixed(`$`))
public macro DatabaseFunction<each T: SQL.QueryRepresentable & SQL.QueryExpression>(
    _ name: String = "",
    as representableFunctionType: ((repeat each T) -> Void).Type,
    isDeterministic: Bool = false
) =
    #externalMacro(
        module: "SQLite_Macros_Implementation",
        type: "DatabaseFunctionMacro"
    )

@attached(peer, names: overloaded, prefixed(`$`))
public macro DatabaseFunction<each T: SQL.QueryRepresentable & SQL.QueryExpression, R: SQL.QueryBindable>(
    _ name: String = "",
    as representableFunctionType: ((any Swift.Sequence<(repeat each T)>) -> R).Type,
    isDeterministic: Bool = false
) =
    #externalMacro(
        module: "SQLite_Macros_Implementation",
        type: "DatabaseFunctionMacro"
    )

@attached(peer, names: overloaded, prefixed(`$`))
public macro DatabaseFunction<each T: SQL.QueryRepresentable & SQL.QueryExpression>(
    _ name: String = "",
    as representableFunctionType: ((any Swift.Sequence<(repeat each T)>) -> Void).Type,
    isDeterministic: Bool = false
) =
    #externalMacro(
        module: "SQLite_Macros_Implementation",
        type: "DatabaseFunctionMacro"
    )

@attached(peer, names: overloaded, prefixed(`$`))
public macro DatabaseFunction<R: SQL.QueryBindable>(
    _ name: String = "",
    as representableType: R.Type,
    isDeterministic: Bool = false
) =
    #externalMacro(
        module: "SQLite_Macros_Implementation",
        type: "DatabaseFunctionMacro"
    )

@_documentation(visibility: private)
@freestanding(declaration)
public macro SQLiteIsolationCheck<each Input, Output>(
    // swift-linter:disable:next untyped throws
    // REASON: the macro only checks the isolation of the user's closure, which may throw any error; a typed throws here would reject such closures.
    collation: (repeat each Input) throws -> Output
) =
    #externalMacro(
        module: "SQLite_Macros_Implementation",
        type: "IsolationCheckMacro"
    )

@_documentation(visibility: private)
@freestanding(declaration)
public macro SQLiteIsolationCheck<each Input, Output>(
    // swift-linter:disable:next untyped throws
    // REASON: the macro only checks the isolation of the user's closure, which may throw any error; a typed throws here would reject such closures.
    collation: @MainActor (repeat each Input) throws -> Output
) =
    #externalMacro(
        module: "SQLite_Macros_Implementation",
        type: "MainActorIsolationCheckMacro"
    )

@_documentation(visibility: private)
@freestanding(declaration)
public macro SQLiteIsolationCheck<each Input, Output>(
    // swift-linter:disable:next untyped throws
    // REASON: the macro only checks the isolation of the user's closure, which may throw any error; a typed throws here would reject such closures.
    function: (repeat each Input) throws -> Output
) =
    #externalMacro(
        module: "SQLite_Macros_Implementation",
        type: "IsolationCheckMacro"
    )

@_documentation(visibility: private)
@freestanding(declaration)
public macro SQLiteIsolationCheck<each Input, Output>(
    // swift-linter:disable:next untyped throws
    // REASON: the macro only checks the isolation of the user's closure, which may throw any error; a typed throws here would reject such closures.
    function: @MainActor (repeat each Input) throws -> Output
) =
    #externalMacro(
        module: "SQLite_Macros_Implementation",
        type: "MainActorIsolationCheckMacro"
    )

@_documentation(visibility: private)
@freestanding(declaration)
public macro SQLiteIsolationCheck(
    property: () -> Void
) =
    #externalMacro(
        module: "SQLite_Macros_Implementation",
        type: "IsolationCheckMacro"
    )

@_documentation(visibility: private)
@freestanding(declaration)
public macro SQLiteIsolationCheck(
    property: @MainActor () -> Void
) =
    #externalMacro(
        module: "SQLite_Macros_Implementation",
        type: "MainActorIsolationCheckMacro"
    )

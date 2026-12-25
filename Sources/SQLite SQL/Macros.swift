#if SQL
    public import SQL

    @attached(peer, names: overloaded, prefixed(`$`))
    public macro DatabaseCollation(_ name: String = "") =
        #externalMacro(
            module: "SQLite_Macros_Implementation",
            type: "Plugin.Collation"
        )

    @attached(peer, names: overloaded, prefixed(`$`))
    public macro DatabaseFunction(
        _ name: String = "",
        isDeterministic: Bool = false
    ) =
        #externalMacro(
            module: "SQLite_Macros_Implementation",
            type: "Plugin.Function"
        )

    @attached(peer, names: overloaded, prefixed(`$`))
    public macro DatabaseFunction<each T: SQL.Query.Representable & SQL.Query.Expression, R: SQL.Query.Bindable>(
        _ name: String = "",
        as representableFunctionType: ((repeat each T) -> R).Type,
        isDeterministic: Bool = false
    ) =
        #externalMacro(
            module: "SQLite_Macros_Implementation",
            type: "Plugin.Function"
        )

    @attached(peer, names: overloaded, prefixed(`$`))
    public macro DatabaseFunction<each T: SQL.Query.Representable & SQL.Query.Expression>(
        _ name: String = "",
        as representableFunctionType: ((repeat each T) -> Void).Type,
        isDeterministic: Bool = false
    ) =
        #externalMacro(
            module: "SQLite_Macros_Implementation",
            type: "Plugin.Function"
        )

    @attached(peer, names: overloaded, prefixed(`$`))
    public macro DatabaseFunction<each T: SQL.Query.Representable & SQL.Query.Expression, R: SQL.Query.Bindable>(
        _ name: String = "",
        as representableFunctionType: ((any Swift.Sequence<(repeat each T)>) -> R).Type,
        isDeterministic: Bool = false
    ) =
        #externalMacro(
            module: "SQLite_Macros_Implementation",
            type: "Plugin.Function"
        )

    @attached(peer, names: overloaded, prefixed(`$`))
    public macro DatabaseFunction<each T: SQL.Query.Representable & SQL.Query.Expression>(
        _ name: String = "",
        as representableFunctionType: ((any Swift.Sequence<(repeat each T)>) -> Void).Type,
        isDeterministic: Bool = false
    ) =
        #externalMacro(
            module: "SQLite_Macros_Implementation",
            type: "Plugin.Function"
        )

    @attached(peer, names: overloaded, prefixed(`$`))
    public macro DatabaseFunction<R: SQL.Query.Bindable>(
        _ name: String = "",
        as representableType: R.Type,
        isDeterministic: Bool = false
    ) =
        #externalMacro(
            module: "SQLite_Macros_Implementation",
            type: "Plugin.Function"
        )

    @_documentation(visibility: private)
    @freestanding(declaration)
    public macro SQLiteIsolationCheck<each Input, Output, Failure: Swift.Error>(
        collation: (repeat each Input) throws(Failure) -> Output
    ) =
        #externalMacro(
            module: "SQLite_Macros_Implementation",
            type: "Plugin.Isolation"
        )

    @_documentation(visibility: private)
    @freestanding(declaration)
    public macro SQLiteIsolationCheck<each Input, Output, Failure: Swift.Error>(
        collation: @MainActor (repeat each Input) throws(Failure) -> Output
    ) =
        #externalMacro(
            module: "SQLite_Macros_Implementation",
            type: "Plugin.Isolation.Main"
        )

    @_documentation(visibility: private)
    @freestanding(declaration)
    public macro SQLiteIsolationCheck<each Input, Output, Failure: Swift.Error>(
        function: (repeat each Input) throws(Failure) -> Output
    ) =
        #externalMacro(
            module: "SQLite_Macros_Implementation",
            type: "Plugin.Isolation"
        )

    @_documentation(visibility: private)
    @freestanding(declaration)
    public macro SQLiteIsolationCheck<each Input, Output, Failure: Swift.Error>(
        function: @MainActor (repeat each Input) throws(Failure) -> Output
    ) =
        #externalMacro(
            module: "SQLite_Macros_Implementation",
            type: "Plugin.Isolation.Main"
        )

    @_documentation(visibility: private)
    @freestanding(declaration)
    public macro SQLiteIsolationCheck(
        property: () -> Void
    ) =
        #externalMacro(
            module: "SQLite_Macros_Implementation",
            type: "Plugin.Isolation"
        )

    @_documentation(visibility: private)
    @freestanding(declaration)
    public macro SQLiteIsolationCheck(
        property: @MainActor () -> Void
    ) =
        #externalMacro(
            module: "SQLite_Macros_Implementation",
            type: "Plugin.Isolation.Main"
        )
#endif

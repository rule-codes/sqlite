#if SQL
    import ISO_9075_2
    import SQL
    public import SQLite_SQL
    internal import SQLite_Shims

    extension SQLite.Connection {
        public func add(function: some SQLite_SQL::SQLite.Function.Window) {
            core.add(function: function)
        }
    }

    extension SQLite.Connection.Core {
        func add(function: some SQLite_SQL::SQLite.Function.Window) {
            unsafe sqlite3_create_window_function(
                pointer,
                function.name,
                function.argumentCount,
                function.textEncoding,
                SQLite.Retained(WindowDatabaseFunctionDefinition(function)).pointer,
                { context, argumentCount, arguments in
                    unsafe WindowDatabaseFunctionContext.row(context) { function throws(ISO.`9075`.`2`.Value.Failure) in
                        unsafe function.decoder.reset(argumentCount: argumentCount, arguments: arguments)
                        try function.state.add(&function.decoder)
                    }
                },
                { context in
                    let function = unsafe WindowDatabaseFunctionContext.current(context)
                    unsafe SQLite.Group<WindowDatabaseFunctionContext>.of(context)?.end()
                    unsafe function?.result(context)
                },
                { context in
                    unsafe WindowDatabaseFunctionContext.current(context)?.result(context)
                },
                { context, argumentCount, arguments in
                    unsafe WindowDatabaseFunctionContext.row(context) { function throws(ISO.`9075`.`2`.Value.Failure) in
                        unsafe function.decoder.reset(argumentCount: argumentCount, arguments: arguments)
                        try function.state.remove(&function.decoder)
                    }
                },
                { unsafe SQLite.Retained<WindowDatabaseFunctionDefinition>.at($0)?.release() }
            )
        }
    }

    private final class WindowDatabaseFunctionDefinition {
        let function: any SQLite_SQL::SQLite.Function.Window
        init(_ function: some SQLite_SQL::SQLite.Function.Window) {
            self.function = function
        }
    }

    private final class WindowDatabaseFunctionContext {
        let state: any WindowDatabaseFunctionStateProtocol
        var decoder: SQLite.Connection.Arguments
        var hasFailed = false
        init(_ body: some SQLite_SQL::SQLite.Function.Window) {
            self.state = WindowDatabaseFunctionState(body)
            self.decoder = SQLite.Connection.Arguments(name: body.name)
        }
    }

    extension WindowDatabaseFunctionContext {
        @unsafe
        static func current(_ context: OpaquePointer?) -> WindowDatabaseFunctionContext? {
            unsafe SQLite.Group<WindowDatabaseFunctionContext>.of(context)?.state {
                unsafe SQLite.Retained<WindowDatabaseFunctionDefinition>.at(sqlite3_user_data(context)).map {
                    WindowDatabaseFunctionContext($0.object.function)
                }
            }
        }

        @unsafe
        static func row(
            _ context: OpaquePointer?,
            _ body: (WindowDatabaseFunctionContext) throws(ISO.`9075`.`2`.Value.Failure) -> Void
        ) {
            let function = unsafe current(context)
            do throws(ISO.`9075`.`2`.Value.Failure) {
                try function.map(body)
            } catch {
                function?.hasFailed = true
                unsafe ISO.`9075`.`2`.Value.invalid(error).result(db: context)
            }
        }

        func result(_ context: OpaquePointer?) {
            guard !hasFailed else { return }
            do throws(ISO.`9075`.`2`.Value.Failure) {
                unsafe try state.value().result(db: context)
            } catch {
                hasFailed = true
                unsafe ISO.`9075`.`2`.Value.invalid(error).result(db: context)
            }
        }
    }

    private protocol WindowDatabaseFunctionStateProtocol: AnyObject {
        func add(_ decoder: inout SQLite.Connection.Arguments) throws(ISO.`9075`.`2`.Value.Failure)
        func remove(_ decoder: inout SQLite.Connection.Arguments) throws(ISO.`9075`.`2`.Value.Failure)
        func value() throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value
    }

    private final class WindowDatabaseFunctionState<
        Body: SQLite_SQL::SQLite.Function.Window
    >: WindowDatabaseFunctionStateProtocol {
        let body: Body
        var state: Body.State
        init(_ body: Body) {
            self.body = body
            self.state = body.initial
        }
    }

    extension WindowDatabaseFunctionState {

        func add(_ decoder: inout SQLite.Connection.Arguments) throws(ISO.`9075`.`2`.Value.Failure) {
            try body.add(body.step(&decoder), to: &state)
        }

        func remove(_ decoder: inout SQLite.Connection.Arguments) throws(ISO.`9075`.`2`.Value.Failure) {
            try body.remove(body.step(&decoder), from: &state)
        }

        func value() throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
            try body.value(of: state)
        }
    }
#endif

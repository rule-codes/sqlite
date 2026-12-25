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
            let definition = unsafe Unmanaged.passRetained(WindowDatabaseFunctionDefinition(function)).toOpaque()
            unsafe sqlite3_create_window_function(
                pointer,
                function.name,
                function.argumentCount,
                function.textEncoding,
                definition,
                { context, argumentCount, arguments in
                    unsafe WindowDatabaseFunctionContext.row(context) { function throws(ISO.`9075`.`2`.Value.Failure) in
                        unsafe function.decoder.reset(argumentCount: argumentCount, arguments: arguments)
                        try function.state.add(&function.decoder)
                    }
                },
                { context in
                    guard let slot = unsafe WindowDatabaseFunctionContext.slot(context) else {
                        unsafe sqlite3_result_error_nomem(context)
                        return
                    }
                    let function = unsafe WindowDatabaseFunctionContext.current(context)
                    unsafe slot.pointee?.release()
                    unsafe slot.pointee = nil
                    unsafe function?.result(context)
                },
                { context in
                    guard let function = unsafe WindowDatabaseFunctionContext.current(context) else {
                        unsafe sqlite3_result_error_nomem(context)
                        return
                    }
                    unsafe function.result(context)
                },
                { context, argumentCount, arguments in
                    unsafe WindowDatabaseFunctionContext.row(context) { function throws(ISO.`9075`.`2`.Value.Failure) in
                        unsafe function.decoder.reset(argumentCount: argumentCount, arguments: arguments)
                        try function.state.remove(&function.decoder)
                    }
                },
                { definition in
                    guard let definition = unsafe definition else { return }
                    unsafe Unmanaged<WindowDatabaseFunctionDefinition>.fromOpaque(definition).release()
                }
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
        static func slot(_ context: OpaquePointer?) -> UnsafeMutablePointer<Unmanaged<WindowDatabaseFunctionContext>?>? {
            let size = unsafe MemoryLayout<Unmanaged<WindowDatabaseFunctionContext>?>.size
            guard let memory = unsafe sqlite3_aggregate_context(context, Int32(size)) else { return nil }
            return unsafe memory.assumingMemoryBound(to: Unmanaged<WindowDatabaseFunctionContext>?.self)
        }

        static func current(_ context: OpaquePointer?) -> WindowDatabaseFunctionContext? {
            guard let slot = unsafe slot(context) else { return nil }
            if let held = unsafe slot.pointee { return unsafe held.takeUnretainedValue() }
            let definition = unsafe Unmanaged<WindowDatabaseFunctionDefinition>
                .fromOpaque(sqlite3_user_data(context))
                .takeUnretainedValue()
            let created = WindowDatabaseFunctionContext(definition.function)
            unsafe slot.pointee = Unmanaged.passRetained(created)
            return created
        }

        static func row(
            _ context: OpaquePointer?,
            _ body: (WindowDatabaseFunctionContext) throws(ISO.`9075`.`2`.Value.Failure) -> Void
        ) {
            guard let function = unsafe current(context) else {
                unsafe sqlite3_result_error_nomem(context)
                return
            }
            do throws(ISO.`9075`.`2`.Value.Failure) {
                try body(function)
            } catch {
                function.hasFailed = true
                unsafe sqlite3_result_error(context, error.description, -1)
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

#if SQL
    internal import Byte
    internal import IETF_RFC_9562
    import ISO_9075_2
    import SQL
    public import SQLite_SQL
    internal import SQLite_Shims

    extension SQLite.Connection {
        public func add(function: some SQLite_SQL::SQLite.Function.Scalar) {
            core.add(function: function)
        }

        public func add(function: some SQLite_SQL::SQLite.Function.Aggregate) {
            core.add(function: function)
        }

        public func remove(function: some SQLite_SQL::SQLite.Function.`Protocol`) {
            core.remove(function: function)
        }
    }

    extension SQLite.Connection.Core {
        func add(function: some SQLite_SQL::SQLite.Function.Scalar) {
            unsafe register(
                function,
                keeping: SQLite.Retained(ScalarDatabaseFunctionDefinition(function)).pointer,
                scalar: { context, argumentCount, arguments in
                    let definition = unsafe SQLite.Retained<ScalarDatabaseFunctionDefinition>.at(sqlite3_user_data(context))
                    unsafe definition?.object.call(context, argumentCount, arguments)
                },
                destroy: { unsafe SQLite.Retained<ScalarDatabaseFunctionDefinition>.at($0)?.release() }
            )
        }

        func add(function: some SQLite_SQL::SQLite.Function.Aggregate) {
            unsafe register(
                function,
                keeping: SQLite.Retained(AggregateDatabaseFunctionDefinition(function)).pointer,
                step: { context, argumentCount, arguments in
                    unsafe AggregateDatabaseFunctionContext.current(context)?.step(context, argumentCount, arguments)
                },
                final: { context in
                    let function = unsafe AggregateDatabaseFunctionContext.current(context)
                    unsafe SQLite.Group<AggregateDatabaseFunctionContext>.of(context)?.end()
                    unsafe function?.iterator.result.result(db: context)
                },
                destroy: { unsafe SQLite.Retained<AggregateDatabaseFunctionDefinition>.at($0)?.release() }
            )
        }

        func remove(function: some SQLite_SQL::SQLite.Function.`Protocol`) {
            unsafe register(function)
        }

        @unsafe
        private func register(
            _ function: some SQLite_SQL::SQLite.Function.`Protocol`,
            keeping definition: UnsafeMutableRawPointer? = nil,
            scalar: sqlite_shims_call? = nil,
            step: sqlite_shims_call? = nil,
            final: (@convention(c) (OpaquePointer?) -> Void)? = nil,
            destroy: (@convention(c) (UnsafeMutableRawPointer?) -> Void)? = nil
        ) {
            unsafe sqlite3_create_function_v2(
                pointer,
                function.name,
                function.argumentCount,
                function.textEncoding,
                definition,
                scalar,
                step,
                final,
                destroy
            )
        }
    }

    extension SQLite_SQL::SQLite.Function.`Protocol` {
        var argumentCount: Int32 {
            Int32(clamping: argumentCount ?? -1)
        }

        var textEncoding: Int32 {
            SQLITE_UTF8 | (isDeterministic ? SQLITE_DETERMINISTIC : 0)
        }
    }

    private final class ScalarDatabaseFunctionDefinition {
        let function: any SQLite_SQL::SQLite.Function.Scalar
        var decoder: SQLite.Connection.Arguments
        init(_ function: some SQLite_SQL::SQLite.Function.Scalar) {
            self.function = function
            self.decoder = SQLite.Connection.Arguments(name: function.name)
        }
    }

    extension ScalarDatabaseFunctionDefinition {
        func call(_ context: OpaquePointer?, _ argumentCount: Int32, _ arguments: UnsafeMutablePointer<OpaquePointer?>?) {
            unsafe decoder.reset(argumentCount: argumentCount, arguments: arguments)
            do throws(ISO.`9075`.`2`.Value.Failure) {
                unsafe try function.invoke(&decoder).result(db: context)
            } catch {
                unsafe ISO.`9075`.`2`.Value.invalid(error).result(db: context)
            }
        }
    }

    private final class AggregateDatabaseFunctionDefinition {
        let function: any SQLite_SQL::SQLite.Function.Aggregate
        init(_ function: some SQLite_SQL::SQLite.Function.Aggregate) {
            self.function = function
        }
    }

    private final class AggregateDatabaseFunctionContext {
        let iterator: any AggregateDatabaseFunctionIteratorProtocol
        var decoder: SQLite.Connection.Arguments
        init(_ body: some SQLite_SQL::SQLite.Function.Aggregate) {
            self.iterator = AggregateDatabaseFunctionIterator(body)
            self.decoder = SQLite.Connection.Arguments(name: body.name)
        }
    }

    private protocol AggregateDatabaseFunctionIteratorProtocol<Body> {
        associatedtype Body: SQLite_SQL::SQLite.Function.Aggregate

        var body: Body { get }
        func step(_ decoder: inout some SQL.Query.Decoder) throws(ISO.`9075`.`2`.Value.Failure)
        var result: ISO.`9075`.`2`.Value { get }
    }

    private final class AggregateDatabaseFunctionIterator<
        Body: SQLite_SQL::SQLite.Function.Aggregate
    >: AggregateDatabaseFunctionIteratorProtocol {
        let body: Body
        var elements: [Body.Element] = []
        init(_ body: Body) {
            self.body = body
        }
    }

    extension ISO.`9075`.`2`.Value {
        func result(db: OpaquePointer?) {
            switch self {
            case .null:
                unsafe sqlite3_result_null(db)

            case .bool(let bool):
                unsafe Self.int(bool ? 1 : 0).result(db: db)

            case .int(let int):
                unsafe sqlite3_result_int64(db, int)

            case .double(let double):
                unsafe sqlite3_result_double(db, double)

            case .text(let text), .decimal(let text):
                unsafe text.result(db: db)

            case .timestamp(let instant):
                do throws(ISO.`9075`.`2`.Value.Failure) {
                    unsafe try ISO.`9075`.`2`.Literal.timestamp(instant).result(db: db)
                } catch {
                    unsafe Self.invalid(error).result(db: db)
                }

            case .uuid(let uuid):
                unsafe String(uuid).lowercased().result(db: db)

            case .json(let bytes):
                unsafe bytes.withUnsafeBytes { unsafe String(decoding: $0, as: UTF8.self) }.result(db: db)

            case .blob(let blob) where blob.isEmpty:
                unsafe sqlite3_result_zeroblob(db, 0)

            case .blob(let blob):
                blob.withUnsafeBytes {
                    unsafe sqlite3_result_blob64(db, $0.baseAddress, sqlite3_uint64($0.count), SQLITE_TRANSIENT)
                }

            case .array:
                unsafe Self.invalid(Failure("SQLite has no array values")).result(db: db)

            case .invalid(let failure):
                unsafe sqlite3_result_error(db, failure.description, -1)
            }
        }
    }

    extension String {
        fileprivate func result(db: OpaquePointer?) {
            var text = self
            text.withUTF8 { utf8 in
                let characters = unsafe UnsafeRawPointer(utf8.baseAddress)?.assumingMemoryBound(to: CChar.self)
                unsafe sqlite3_result_text64(db, characters, sqlite3_uint64(utf8.count), SQLITE_TRANSIENT, UInt8(SQLITE_UTF8))
            }
        }
    }

    let SQLITE_TRANSIENT = unsafe unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    extension AggregateDatabaseFunctionContext {
        @unsafe
        static func current(_ context: OpaquePointer?) -> AggregateDatabaseFunctionContext? {
            unsafe SQLite.Group<AggregateDatabaseFunctionContext>.of(context)?.state {
                unsafe SQLite.Retained<AggregateDatabaseFunctionDefinition>.at(sqlite3_user_data(context)).map {
                    AggregateDatabaseFunctionContext($0.object.function)
                }
            }
        }

        func step(_ context: OpaquePointer?, _ argumentCount: Int32, _ arguments: UnsafeMutablePointer<OpaquePointer?>?) {
            unsafe decoder.reset(argumentCount: argumentCount, arguments: arguments)
            do throws(ISO.`9075`.`2`.Value.Failure) {
                try iterator.step(&decoder)
            } catch {
                unsafe ISO.`9075`.`2`.Value.invalid(error).result(db: context)
            }
        }
    }

    extension AggregateDatabaseFunctionIterator {
        var result: ISO.`9075`.`2`.Value {
            do throws(ISO.`9075`.`2`.Value.Failure) {
                return try invoke()
            } catch {
                return .invalid(error)
            }
        }

        private func invoke() throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
            try body.invoke(elements)
        }

        func step(_ decoder: inout some SQL.Query.Decoder) throws(ISO.`9075`.`2`.Value.Failure) {
            elements.append(try body.step(&decoder))
        }
    }
#endif

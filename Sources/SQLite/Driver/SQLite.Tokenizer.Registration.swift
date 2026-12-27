#if SQL
    public import ISO_9075_3
    internal import SQLite_Handle
    internal import SQLite_Handle_Error
    public import SQLite_SQL
    internal import SQLite_Shims

    extension SQLite.Tokenizer {
        @safe
        final class Registration {
            // SAFETY: the connection owns the registration and releases it when it closes, so it never outlives the core.
            unowned(unsafe) let core: SQLite.Connection.Core

            let api: UnsafeMutablePointer<fts5_api>

            let make: ([String]) throws(SQLite.Error) -> any SQLite.Tokenizer.`Protocol`

            init(
                core: SQLite.Connection.Core,
                api: UnsafeMutablePointer<fts5_api>,
                make: @escaping ([String]) throws(SQLite.Error) -> any SQLite.Tokenizer.`Protocol`
            ) {
                unsafe self.core = core
                unsafe self.api = api
                self.make = make
            }
        }
    }

    extension SQLite.Connection {
        public func add(tokenizer: (some SQLite.Tokenizer.`Protocol`).Type) throws(ISO.`9075`.`3`.Error) {
            do throws(SQLite.Error) {
                try core.add(tokenizer: tokenizer)
            } catch {
                throw ISO.`9075`.`3`.Error(error)
            }
        }
    }

    extension SQLite.Connection.Core {
        func add<Tokenizer: SQLite.Tokenizer.`Protocol`>(tokenizer: Tokenizer.Type) throws(SQLite.Error) {
            guard let api = unsafe fts5 else {
                throw SQLite.Error(extendedCode: .error, message: "this SQLite has no FTS5")
            }
            let registration = unsafe SQLite.Tokenizer.Registration(core: self, api: api) {
                (arguments: [String]) throws(SQLite.Error) -> any SQLite.Tokenizer.`Protocol` in
                try Tokenizer(arguments: arguments)
            }
            var methods = unsafe fts5_tokenizer(
                xCreate: { context, arguments, count, output in
                    unsafe SQLite.Retained<SQLite.Tokenizer.Registration>.at(context)
                        .map { unsafe SQLite.Tokenizer.Instance.create($0.object, arguments, count, output) } ?? SQLITE_MISUSE
                },
                xDelete: { kept in
                    unsafe SQLite.Retained<SQLite.Tokenizer.Instance>.at(UnsafeMutableRawPointer(kept))?.release()
                },
                xTokenize: { kept, context, flags, text, count, token in
                    unsafe SQLite.Retained<SQLite.Tokenizer.Instance>.at(UnsafeMutableRawPointer(kept))
                        .map { unsafe $0.object.tokenize(context: context, flags: flags, text: text, count: count, token: token) } ?? SQLITE_MISUSE
                }
            )
            let retained = SQLite.Retained(registration)
            let code = unsafe api.pointee.xCreateTokenizer?(api, Tokenizer.name, retained.pointer, &methods) { context in
                unsafe SQLite.Retained<SQLite.Tokenizer.Registration>.at(context)?.release()
            }
            guard code == SQLITE_OK else {
                retained.release()
                throw SQLite.Error(extendedCode: .noMemory, message: "FTS5 had no memory for the tokenizer \(Tokenizer.name)")
            }
        }
    }
#endif

#if SQL
    internal import SQLite_Handle
    internal import SQLite_Handle_Error
    internal import SQLite_SQL
    internal import SQLite_Shims

    extension SQLite.Tokenizer.Instance {
        @safe
        final class Builtin {
            private var methods: fts5_tokenizer

            private let handle: OpaquePointer

            init(_ base: SQLite.Tokenizer.Base, api: UnsafeMutablePointer<fts5_api>) throws(SQLite.Error) {
                var context: UnsafeMutableRawPointer?
                var methods = fts5_tokenizer()
                guard unsafe api.pointee.xFindTokenizer?(api, base.name, &context, &methods) == SQLITE_OK else {
                    throw SQLite.Error(extendedCode: .error, message: "FTS5 has no tokenizer named \(base.name)")
                }
                let copies = unsafe base.arguments.map { argument in
                    let characters = argument.utf8CString
                    let copy = UnsafeMutablePointer<CChar>.allocate(capacity: characters.count)
                    _ = unsafe UnsafeMutableBufferPointer(start: copy, count: characters.count).initialize(fromContentsOf: characters)
                    return unsafe copy
                }
                defer {
                    for unsafe copy in unsafe copies { unsafe copy.deallocate() }
                }
                var arguments: [UnsafePointer<CChar>?] = unsafe copies.map { unsafe UnsafePointer($0) }
                var handle: OpaquePointer?
                let code = arguments.withUnsafeMutableBufferPointer { words in
                    Int32(exactly: words.count).flatMap { unsafe methods.xCreate?(context, words.baseAddress, $0, &handle) }
                }
                guard code == SQLITE_OK, let handle = unsafe handle else {
                    throw SQLite.Error(
                        extendedCode: .error,
                        message: "the tokenizer \(base.name) refused the arguments \(base.arguments)"
                    )
                }
                self.methods = methods
                unsafe self.handle = handle
            }

            deinit {
                unsafe methods.xDelete?(handle)
            }
        }
    }

    extension SQLite.Tokenizer.Instance.Builtin {
        private struct Collected {
            var tokens: [SQLite.Tokenizer.Token] = []
        }

        func tokens(flags: Int32, text: UnsafePointer<CChar>?, count: Int32) throws(SQLite.Error) -> [SQLite.Tokenizer.Token] {
            var collected = Collected()
            let code = withUnsafeMutablePointer(to: &collected) { collected in
                unsafe methods.xTokenize?(handle, UnsafeMutableRawPointer(collected), flags, text, count) {
                    context,
                    flags,
                    token,
                    length,
                    start,
                    end in
                    let bytes = unsafe UnsafeRawBufferPointer(start: token, bytes: length)
                    let start = Int(start)
                    unsafe context?.assumingMemoryBound(to: Collected.self).pointee.tokens.append(
                        SQLite.Tokenizer.Token(
                            String(decoding: bytes, as: UTF8.self),
                            at: start..<Swift.max(start, Int(end)),
                            colocated: flags & 0x0001 != 0
                        )
                    )
                    return SQLITE_OK
                }
            }
            guard code == SQLITE_OK else {
                throw SQLite.Error(extendedCode: .noMemory, message: "a tokenizer of FTS5 ran out of memory")
            }
            return collected.tokens
        }
    }
#endif

#if SQL
    internal import SQLite_SQL
    internal import SQLite_Shims

    extension SQLite.Tokenizer {
        final class Instance {
            let registration: SQLite.Tokenizer.Registration

            let tokenizer: any SQLite.Tokenizer.`Protocol`

            let base: SQLite.Tokenizer.Instance.Builtin?

            init(registration: SQLite.Tokenizer.Registration, arguments: [String]) throws(SQLite.Error) {
                self.registration = registration
                let tokenizer = try registration.make(arguments)
                self.tokenizer = tokenizer
                if let base = tokenizer.base {
                    self.base = try unsafe Builtin(base, api: registration.api)
                } else {
                    self.base = nil
                }
            }
        }
    }

    extension SQLite.Tokenizer.Instance {
        static func create(
            _ context: UnsafeMutableRawPointer?,
            _ arguments: UnsafeMutablePointer<UnsafePointer<CChar>?>?,
            _ count: Int32,
            _ output: UnsafeMutablePointer<OpaquePointer?>?
        ) -> Int32 {
            guard let context = unsafe context, let output = unsafe output else { return SQLITE_MISUSE }
            let registration = unsafe Unmanaged<SQLite.Tokenizer.Registration>.fromOpaque(context).takeUnretainedValue()
            let words = (0..<Int(count)).map { index in
                unsafe arguments?[index].map { unsafe String(cString: $0) } ?? ""
            }
            do throws(SQLite.Error) {
                let made = try SQLite.Tokenizer.Instance(registration: registration, arguments: words)
                unsafe output.pointee = OpaquePointer(Unmanaged.passRetained(made).toOpaque())
                return SQLITE_OK
            } catch {
                return unsafe registration.core.raise(error)
            }
        }

        func tokenize(
            context: UnsafeMutableRawPointer?,
            flags: Int32,
            text: UnsafePointer<CChar>?,
            count: Int32,
            token: sqlite_shims_fts5_token
        ) -> Int32 {
            do throws(SQLite.Error) {
                let bytes = unsafe UnsafeRawBufferPointer(start: text, count: text == nil ? 0 : Int(count))
                guard let string = unsafe String(validating: bytes, as: UTF8.self) else {
                    throw SQLite.Error(extendedCode: .mismatch, message: "the text to tokenize is not UTF-8")
                }
                let built = try base.map { base throws(SQLite.Error) in
                    unsafe try base.tokens(flags: flags, text: text, count: count)
                }
                let tokens = try tokenizer.tokens(in: string, for: SQLite.Tokenizer.Reason(flags: flags), base: built ?? [])
                try Self.check(tokens, in: string.utf8)
                for word in tokens {
                    var copy = word.text
                    let code = copy.withUTF8 { utf8 in
                        unsafe utf8.withMemoryRebound(to: CChar.self) { characters in
                            var empty: CChar = 0
                            return withUnsafePointer(to: &empty) { empty in
                                unsafe token(
                                    context,
                                    word.colocated ? 0x0001 : 0,
                                    characters.baseAddress ?? empty,
                                    Int32(characters.count),
                                    Int32(word.range.lowerBound),
                                    Int32(word.range.upperBound)
                                )
                            }
                        }
                    }
                    guard code == SQLITE_OK else { return code }
                }
                return SQLITE_OK
            } catch {
                return unsafe registration.core.raise(error)
            }
        }

        private static func check(_ tokens: [SQLite.Tokenizer.Token], in text: String.UTF8View) throws(SQLite.Error) {
            if tokens.first?.colocated == true {
                throw SQLite.Error(extendedCode: .range, message: "the first token has no token to stand with")
            }
            let length = text.count
            for token in tokens {
                let range = token.range
                guard range.lowerBound >= 0, range.upperBound <= length else {
                    throw SQLite.Error(extendedCode: .range, message: "token range \(range) is outside the text of \(length) bytes")
                }
                for offset in [range.lowerBound, range.upperBound] where offset < length {
                    guard text[text.index(text.startIndex, offsetBy: offset)] & 0xC0 != 0x80 else {
                        throw SQLite.Error(extendedCode: .range, message: "token range \(range) cuts a character")
                    }
                }
            }
        }
    }
#endif

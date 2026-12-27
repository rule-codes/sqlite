#if SQL
    package import ISO_9075_2
    import ISO_9075_3
    package import SQL

    extension ISO.`9075`.`2`.Fragment {
        package init<each Argument: SQL.Query.Bindable>(text sql: String, binding arguments: repeat each Argument) {
            self.init(text: sql, arguments: Self.values(repeat each arguments))
        }

        package static func values<each Argument: SQL.Query.Bindable>(
            _ arguments: repeat each Argument
        ) -> [ISO.`9075`.`2`.Value] {
            var count = 0
            for _ in repeat each arguments { count += 1 }
            var values: [ISO.`9075`.`2`.Value] = []
            values.reserveCapacity(count)
            for argument in repeat each arguments {
                values.append(argument.parameter)
            }
            return values
        }

        package init(text sql: String, arguments: [ISO.`9075`.`2`.Value]) {
            var segments: [Segment] = []
            segments.reserveCapacity(2 * arguments.count + 1)
            var start = sql.startIndex
            var quote: UTF8.CodeUnit?
            var remaining = arguments[...]
            for index in sql.utf8.indices {
                let byte = sql.utf8[index]
                if let open = quote {
                    if byte == open { quote = nil }
                } else if byte == UInt8(ascii: "'") || byte == UInt8(ascii: "\"") {
                    quote = byte
                } else if byte == UInt8(ascii: "?"), let argument = remaining.popFirst() {
                    if start != index { segments.append(.sql(String(sql[start..<index]))) }
                    segments.append(.value(argument))
                    start = sql.utf8.index(after: index)
                }
            }
            if start != sql.endIndex { segments.append(.sql(String(sql[start...]))) }
            self.init(segments: segments)
        }
    }
#endif

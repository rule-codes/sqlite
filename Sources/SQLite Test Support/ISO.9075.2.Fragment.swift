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
            var buffer = ""
            var quote: Character?
            var remaining = arguments[...]
            for character in sql {
                if let open = quote {
                    if character == open { quote = nil }
                    buffer.append(character)
                } else if character == "'" || character == "\"" {
                    quote = character
                    buffer.append(character)
                } else if character == "?", let argument = remaining.popFirst() {
                    if !buffer.isEmpty {
                        segments.append(.sql(buffer))
                        buffer = ""
                    }
                    segments.append(.value(argument))
                } else {
                    buffer.append(character)
                }
            }
            if !buffer.isEmpty { segments.append(.sql(buffer)) }
            self.init(segments: segments)
        }
    }
#endif

package import ISO_9075_Call_Level_Interface
package import ISO_9075_Foundation
package import SQL

extension ISO.`9075`.Fragment {
    /// `sql` with each `?` outside a quoted literal or identifier bound to the next of `arguments`, in order.
    package init<each Argument: SQL.Query.Bindable>(text sql: String, binding arguments: repeat each Argument) {
        self.init(text: sql, arguments: Self.values(repeat each arguments))
    }

    /// The value each of `arguments` binds, in order.
    package static func values<each Argument: SQL.Query.Bindable>(
        _ arguments: repeat each Argument
    ) -> [ISO.`9075`.Value] {
        var count = 0
        for _ in repeat each arguments { count += 1 }
        var values: [ISO.`9075`.Value] = []
        values.reserveCapacity(count)
        for argument in repeat each arguments {
            values.append(argument.queryBinding)
        }
        return values
    }

    /// `sql` with each `?` outside a quoted literal or identifier bound to the next of `arguments`.
    package init(text sql: String, arguments: [ISO.`9075`.Value]) {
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

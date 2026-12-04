package import ISO_9075_Call_Level_Interface
package import ISO_9075_Foundation

extension ISO.`9075`.Fragment {
    /// `sql` with each `?` outside a quoted literal or identifier bound to the next of `arguments`.
    package init(text sql: String, arguments: [ISO.`9075`.Value]) {
        var segments: [Segment] = []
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

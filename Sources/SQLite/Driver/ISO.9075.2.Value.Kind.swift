#if SQL
    internal import ISO_9075_2

    extension ISO.`9075`.`2`.Value.Kind {
        init?(declared: String) {
            let type = declared.uppercased()
            if type.hasPrefix("BOOL") {
                self = .bool
            } else if type == "UUID" {
                self = .uuid
            } else if type.hasPrefix("TIMESTAMP") || type.hasPrefix("DATETIME") {
                self = .timestamp
            } else if type.hasPrefix("JSON") {
                self = .json
            } else if type.hasPrefix("NUMERIC") || type.hasPrefix("DECIMAL") {
                self = .decimal
            } else if type.contains("INT") {
                self = .int
            } else if type.contains("CHAR") || type.contains("CLOB") || type.contains("TEXT") {
                self = .text
            } else if type.contains("BLOB") || type.isEmpty {
                self = .blob
            } else if type.contains("REAL") || type.contains("FLOA") || type.contains("DOUB") {
                self = .double
            } else {
                return nil
            }
        }
    }
#endif

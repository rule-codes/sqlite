#if SQL
    internal import ISO_9075_3

    extension ISO.`9075`.`3`.Diagnostic {
        static var absent: Self {
            Self(state: State(rawValue: "02000") ?? .generalError, message: "no row has the primary key")
        }
    }
#endif

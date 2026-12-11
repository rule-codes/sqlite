internal import ISO_9075_Call_Level_Interface

extension ISO.`9075`.Diagnostic {
    static var absent: Self {
        Self(state: State(rawValue: "02000") ?? .generalError, message: "no row has the primary key")
    }
}

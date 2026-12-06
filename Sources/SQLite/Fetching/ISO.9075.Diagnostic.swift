internal import ISO_9075_Call_Level_Interface

extension ISO.`9075`.Diagnostic {
    /// What `find` throws when no row has its primary key: SQLSTATE `02000`, no data.
    static var absent: Self {
        Self(state: State(rawValue: "02000") ?? .generalError, message: "no row has the primary key")
    }
}

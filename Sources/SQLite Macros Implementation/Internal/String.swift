#if SQL
    extension String {
        var withoutBackticks: String {
            guard first == "`", dropFirst().last == "`" else { return self }
            return String(dropFirst().dropLast())
        }
    }
#endif

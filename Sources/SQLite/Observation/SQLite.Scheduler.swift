#if SQL && Observation
    public import SQLite_SQL
    extension SQLite {
        @frozen public struct Scheduler: Sendable {
            package let deliver: @MainActor @Sendable (() -> Void) -> Void

            package init(_ deliver: @escaping @MainActor @Sendable (() -> Void) -> Void) {
                self.deliver = deliver
            }
        }
    }

    extension SQLite.Scheduler {
        public static var immediate: Self { Self { change in change() } }
    }
#endif

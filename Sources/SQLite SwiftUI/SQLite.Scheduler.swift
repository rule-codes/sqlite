#if SQL && Observation && canImport(SwiftUI)
    public import SQLite
    public import SQLite_SQL
    public import SwiftUI

    extension SQLite.Scheduler {
        public static func animation(_ animation: Animation?) -> Self {
            Self { change in withAnimation(animation) { change() } }
        }
    }
#endif

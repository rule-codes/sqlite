#if Observation && canImport(SwiftUI)
    public import SQLite
    public import SwiftUI

    extension SQLite.Scheduler {
        /// As ``immediate``, with every later value taken inside `animation`, as sqlite-data's `.animation(_:)`
        /// scheduler.
        public static func animation(_ animation: Animation?) -> Self {
            Self { change in withAnimation(animation) { change() } }
        }
    }
#endif

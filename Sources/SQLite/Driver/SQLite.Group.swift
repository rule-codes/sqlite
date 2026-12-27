#if SQL
    internal import SQLite_SQL
    internal import SQLite_Shims

    extension SQLite {
        @safe
        struct Group<State: AnyObject> {
            let slot: UnsafeMutablePointer<SQLite.Retained<State>?>
        }
    }

    extension SQLite.Group {
        @unsafe
        static func of(_ context: OpaquePointer?) -> Self? {
            let size = Int32(clamping: MemoryLayout<SQLite.Retained<State>?>.size)
            return unsafe sqlite3_aggregate_context(context, size).map { memory in
                unsafe Self(slot: memory.assumingMemoryBound(to: SQLite.Retained<State>?.self))
            }
        }

        func state(_ make: () -> State?) -> State? {
            if let held = unsafe slot.pointee { return held.object }
            let made = make()
            unsafe slot.pointee = made.map { SQLite.Retained($0) }
            return made
        }

        func end() {
            unsafe slot.pointee?.release()
            unsafe slot.pointee = nil
        }
    }
#endif

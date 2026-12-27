#if SQL
    import SQL

    func _unselecting<Value>(_ body: () -> Value) -> Value {
        $_isSelecting.withValue(false, operation: body)
    }
#endif

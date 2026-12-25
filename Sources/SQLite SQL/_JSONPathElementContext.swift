#if SQL
    public protocol _JSONPathElementContext {}
    extension _JSONPathElement: _JSONPathElementContext {}
    extension Optional: _JSONPathElementContext where Wrapped == _JSONPathElement {}
#endif

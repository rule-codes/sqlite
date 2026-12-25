#if SQL
    public protocol _OptionalJSONPathContext {}
    extension Optional: _OptionalJSONPathContext {}
    extension _JSONPathCase: _OptionalJSONPathContext {}
#endif

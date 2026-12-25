#if SQL
    public protocol _RequiredJSONPathContext {}
    extension _JSONPathRoot: _RequiredJSONPathContext {}
    extension _JSONPathMember: _RequiredJSONPathContext {}
    extension _JSONPathElement: _RequiredJSONPathContext {}
#endif

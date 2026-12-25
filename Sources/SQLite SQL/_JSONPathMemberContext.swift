#if SQL
    public protocol _JSONPathMemberContext {}
    extension _JSONPathMember: _JSONPathMemberContext {}
    extension _JSONPathCase: _JSONPathMemberContext {}
    extension Optional: _JSONPathMemberContext where Wrapped == _JSONPathMember {}
#endif

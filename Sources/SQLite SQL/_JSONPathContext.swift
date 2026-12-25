#if SQL
    public protocol _JSONPathContext {
        associatedtype _Member = _JSONPathMember
        associatedtype _Element = _JSONPathElement
        associatedtype _Case = _JSONPathCase
    }

    extension _JSONPathRoot: _JSONPathContext {}
    extension _JSONPathMember: _JSONPathContext {}
    extension _JSONPathElement: _JSONPathContext {}

    extension _JSONPathCase: _JSONPathContext {
        public typealias _Member = _JSONPathMember?
        public typealias _Element = _JSONPathElement?
        public typealias _Case = _JSONPathCase?
    }

    extension Optional: _JSONPathContext {
        public typealias _Member = _JSONPathMember?
        public typealias _Element = _JSONPathElement?
        public typealias _Case = _JSONPathCase?
    }
#endif

public import IETF_RFC_4122

extension IETF.RFC.`4122`.UUID {
    @usableFromInline
    package static func random() -> Self {
        unsafe Self.v4 { buffer in
            var generator = SystemRandomNumberGenerator()
            for index in buffer.indices {
                unsafe buffer[index] = generator.next()
            }
        }
    }
}

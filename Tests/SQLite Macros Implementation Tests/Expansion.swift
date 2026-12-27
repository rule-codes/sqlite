#if SQL
    import SQLite_Macros_Implementation
    import SwiftSyntax
    import SwiftSyntaxMacroExpansion
    import SwiftSyntaxMacrosGenericTestSupport
    import Testing

    func expectExpansion(
        diagnostics: [DiagnosticSpec] = [],
        fixed: String? = nil,
        fileID: StaticString = #fileID,
        file: StaticString = #filePath,
        line: UInt = #line,
        column: UInt = #column,
        _ source: () -> String,
        expansion: () -> String
    ) {
        assertMacroExpansion(
            source(),
            expandedSource: expansion(),
            diagnostics: diagnostics,
            macroSpecs: [
                "DatabaseCollation": MacroSpec(type: Plugin.Collation.self),
                "DatabaseFunction": MacroSpec(type: Plugin.Function.self),
                "PassedCheck": MacroSpec(type: Plugin.Isolation.self),
                "FailedCheck": MacroSpec(type: Plugin.Isolation.Main.self),
            ],
            applyFixIts: nil,
            fixedSource: fixed,
            indentationWidth: .spaces(2),
            failureHandler: { failure in
                Issue.record(
                    Comment(rawValue: failure.message),
                    sourceLocation: SourceLocation(
                        fileID: failure.location.fileID,
                        filePath: failure.location.filePath,
                        line: failure.location.line,
                        column: failure.location.column
                    )
                )
            },
            fileID: fileID,
            filePath: file,
            line: line,
            column: column
        )
    }
#endif

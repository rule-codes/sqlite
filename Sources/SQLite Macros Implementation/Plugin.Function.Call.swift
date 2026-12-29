#if SQL
    import SwiftSyntax
    import SwiftSyntaxMacros

    extension Plugin.Function {
        struct Call {
            let input: String
            let names: [String]
            let types: [String]
            let parameters: String
            let values: String
            let labeledValues: String
            let bodyParameters: String
            let output: Output
            let row: Row?
        }
    }

    extension Plugin.Function.Call {
        init?(
            of signature: FunctionSignatureSyntax,
            as representation: FunctionTypeSyntax?,
            in context: some MacroExpansionContext
        ) {
            let parameters = signature.parameterClause.parameters
            var represented = representation?.parameters.makeIterator()
            var names: [String] = []
            var types: [String] = []
            var text = ""
            for parameter in parameters {
                let name = (parameter.secondName ?? parameter.firstName).trimmedDescription
                let type = represented?.next()?.type ?? parameter.type
                guard !type.is(SomeOrAnyTypeSyntax.self) else {
                    context.refuse(
                        parameter.type,
                        "Argument must be of one type, or the only argument and 'some Sequence' of one type"
                    )
                    return nil
                }
                names.append(name)
                types.append(type.trimmedDescription)
                var parameter = parameter
                parameter.type = type.asQueryExpression
                if parameter.defaultValue?.value.is(NilLiteralExprSyntax.self) == true {
                    parameter.defaultValue?.value = ExprSyntax(source: "\(type.trimmed).none")
                }
                text += parameter.description
            }
            let input = types.joined(separator: ", ")
            self.input = types.count == 1 ? input : "(\(input))"
            self.names = names
            self.types = types
            self.parameters = text
            values = names.joined(separator: ", ")
            labeledValues = zip(parameters, names).map { $0.argument($1) }.joined(separator: ", ")
            bodyParameters = parameters.map(\.type.trimmedDescription).joined(separator: ", ")
            output = Output(signature.returnClause, as: representation)
            row = nil
        }

        init?(aggregating signature: FunctionSignatureSyntax, as representation: FunctionTypeSyntax?) {
            let parameters = signature.parameterClause.parameters
            guard
                parameters.count == 1, let parameter = parameters.first,
                var sequence = parameter.type.as(SomeOrAnyTypeSyntax.self),
                sequence.someOrAnySpecifier.tokenKind == .keyword(.some),
                let element = sequence.constraint.sequenceArguments?.type
            else { return nil }
            let represented = representation?.parameters.first?.type.as(SomeOrAnyTypeSyntax.self)?
                .constraint.sequenceArguments?.type
            var columns = represented.map { type in
                type.as(TupleTypeSyntax.self)?.elements.map(\.type) ?? [type]
            }?.makeIterator()

            var names: [String] = []
            var types: [String] = []
            var text = ""
            let elements =
                element.as(TupleTypeSyntax.self)?.elements
                ?? [
                    TupleTypeElementSyntax(
                        firstName: parameter.firstName.tokenKind == .wildcard ? nil : parameter.firstName,
                        secondName: parameter.secondName,
                        type: element
                    )
                ]
            for (offset, element) in elements.enumerated() {
                let type = columns?.next() ?? element.type
                let label = element.firstName?.trimmedDescription
                let name = element.secondName?.trimmedDescription ?? label ?? "p\(offset)"
                names.append(name)
                types.append(type.trimmedDescription)
                let written = label == name ? name : "\(label ?? "_") \(name)"
                text += "\(written): \(type.asQueryExpression), "
            }
            sequence.someOrAnySpecifier.tokenKind = .keyword(.any)
            let bound = parameter.secondName.map { "_ \($0.trimmed)" } ?? "_"
            input = (represented ?? element).trimmedDescription
            self.names = names
            self.types = types
            self.parameters =
                text + "order: (some SQL::SQL.Query.Expression)? = Swift.Bool?.none, "
                + "filter: (some SQL::SQL.Query.Expression<Swift.Bool>)? = Swift.Bool?.none"
            values = "arguments"
            labeledValues = parameter.argument("arguments")
            bodyParameters = "\(bound): \(sequence.trimmed)"
            output = Output(signature.returnClause, as: representation)
            row = Row(
                type: element.trimmedDescription,
                capture: parameter.argument("$0"),
                parameter: "_ arguments: \(parameter.type.trimmed)"
            )
        }

        var isAggregate: Bool { row != nil }

        var count: String {
            guard !types.isEmpty else { return "0" }
            let widths = types.map { "argumentCount = argumentCount.add.saturating(SQLite_SQL::_columnWidth(\($0).self))\n" }.joined()
            return """
                var argumentCount: Cardinal::Cardinal = 0
                \(widths)return Swift.Int(bitPattern: argumentCount)
                """
        }

        func methods(invoking body: String) -> String {
            var decodings = ""
            for (name, type) in zip(names, types) {
                decodings +=
                    "let \(name) = try decoder.decode(SQLite_SQL::_requireQueryRepresentable(\(type).self))\n"
            }
            for name in names {
                decodings += "guard let \(name) else { throw InvalidInvocation() }\n"
            }
            func decoding(_ rest: String) -> String {
                names.isEmpty ? rest : Plugin.Function.failing(decodings + rest)
            }
            let methods: String
            if let row {
                let columns = names.joined(separator: ", ")
                let element = names.count == 1 ? columns : "(\(columns))"
                methods = """
                    SQL::SQL.Query.Aggregate(
                    self.name, \((names + ["order: order", "filter: filter"]).joined(separator: ", "))
                    )
                    }
                    }
                    public func step(
                    _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> \(row.type) {
                    \(decoding(names.isEmpty ? "" : "return \(element)"))
                    }
                    public func invoke(\(row.parameter)) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                    \(body)
                    }
                    """
            } else {
                methods = """
                    SQL::SQL.Expression(
                    "\\(quote: self.name)(\(names.map { "\\(\($0))" }.joined(separator: ", ")))"
                    )
                    }
                    }
                    public func invoke(
                    _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                    \(decoding(body))
                    }
                    """
            }
            return """
                public func callAsFunction(\(parameters)) -> \(output.expression) {
                SQL::$_isSelecting.withValue(false) {
                \(methods)\(names.isEmpty ? "" : "\nprivate struct InvalidInvocation: Swift.Error {}")
                """
        }
    }
#endif

#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        import Foundation
        package import SQL
        package import SQLite_SQL

        extension SQLite.Sync.Engine.State.Serialization {
            package struct Encoded: Hashable, Sendable, SQL.Query.Bindable, SQL.Query.Representable {
                package let text: String

                package init(text: String) {
                    self.text = text
                }
            }
        }

        extension SQLite.Sync.Engine.State.Serialization.Encoded {
            package init(_ serialization: CKSyncEngine.State.Serialization) throws(SQLite.Sync.Engine.Error) {
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
                let json = try SQLite.Sync.Engine.Error.lift { try encoder.encode(serialization) }
                self.init(text: String(decoding: json, as: UTF8.self))
            }

            package func serialization() throws(SQLite.Sync.Engine.Error) -> CKSyncEngine.State.Serialization {
                let json = Data(text.utf8)
                let isArray = text.utf8.prefix(16).contains(UInt8(ascii: "["))
                let strategies: [JSONDecoder.DataDecodingStrategy] =
                    isArray ? [.deferredToData, .base64] : [.base64, .deferredToData]
                var failure = SQLite.Sync.Engine.Error(CocoaError(.coderReadCorrupt))
                for strategy in strategies {
                    let decoder = JSONDecoder()
                    decoder.dataDecodingStrategy = strategy
                    do throws(SQLite.Sync.Engine.Error) {
                        return try SQLite.Sync.Engine.Error.lift {
                            try decoder.decode(CKSyncEngine.State.Serialization.self, from: json)
                        }
                    } catch {
                        failure = error
                    }
                }
                throw failure
            }

            // swift-linter:disable:next compound identifier
            // REASON: the name is the requirement of SQL's query representable and bindable protocols it witnesses.
            package var parameter: ISO.`9075`.Value {
                .text(text)
            }

            package init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
                self.init(text: try String(decoder: &decoder))
            }
        }
    #endif

#endif

#if CloudKit
    #if canImport(CloudKit)
        package import Byte
        package import CloudKit
        import SQL
        import IETF_RFC_4122
        import Time
        import Time_Foundation_Integration
        package import SQLite_SQL

        extension CKRecord {
            func hasSet(key: String) -> Bool {
                self.encryptedValues["\(CKRecord.modification.key)_\(key)"] != nil
                    || self.encryptedValues["\(CKRecord.modification.legacy)_\(key)"] != nil
            }

            @discardableResult
            package func set(
                _ newValue: some CKRecordValueProtocol & Equatable,
                forKey key: CKRecord.FieldKey,
                at userModificationTime: Int64
            ) -> Bool {
                guard
                    encryptedValues[at: key] <= userModificationTime,
                    encryptedValues[key] != newValue
                else { return false }
                encryptedValues[key] = newValue
                encryptedValues[at: key] = userModificationTime
                self.userModificationTime = userModificationTime
                return true
            }

            @discardableResult
            package func set(
                asset newValue: CKAsset,
                forKey key: CKRecord.FieldKey,
                at userModificationTime: Int64,
                files: some SQLite.Sync.Files
            ) -> Bool {
                guard
                    let fileURL = newValue.fileURL,
                    let hash = files.sha256(of: fileURL)
                else { return false }
                guard
                    encryptedValues[at: key] <= userModificationTime,
                    encryptedValues[hash: key] != hash
                else { return false }

                self[key] = newValue
                encryptedValues[hash: key] = hash
                encryptedValues[at: key] = userModificationTime
                self.userModificationTime = userModificationTime
                return true
            }

            @discardableResult
            package func set(
                bytes newValue: [Byte],
                forKey key: CKRecord.FieldKey,
                at userModificationTime: Int64,
                files: some SQLite.Sync.Files
            ) throws(SQLite.Sync.Engine.Error) -> Bool {
                guard encryptedValues[at: key] <= userModificationTime
                else { return false }

                let hash = newValue.sha256
                let fileURL = files.scratch.appending(
                    component:
                        hash
                        .map { ($0 < 16 ? "0" : "") + String($0, radix: 16) }
                        .joined()
                )
                let asset = CKAsset(fileURL: fileURL)
                try files.save(Data(newValue), to: fileURL)
                self[key] = asset
                encryptedValues[at: key] = userModificationTime
                encryptedValues[hash: key] = hash
                self.userModificationTime = userModificationTime
                return true
            }

            @discardableResult
            package func remove(
                forKey key: CKRecord.FieldKey,
                at userModificationTime: Int64
            ) -> Bool {
                guard encryptedValues[at: key] <= userModificationTime
                else {
                    return false
                }
                if encryptedValues[key] != nil {
                    encryptedValues[key] = nil
                    encryptedValues[at: key] = userModificationTime
                    self.userModificationTime = userModificationTime
                    return true
                } else if self[key] != nil {
                    self[key] = nil
                    encryptedValues[at: key] = userModificationTime
                    self.userModificationTime = userModificationTime
                    return true
                } else if !hasSet(key: key) {
                    encryptedValues[at: key] = userModificationTime
                    self.userModificationTime = userModificationTime
                }
                return false
            }

            func update<T: SQL.Keyed.Table>(
                with row: T,
                userModificationTime: Int64,
                fieldTimes: [String: Int64],
                files: some SQLite.Sync.Files,
                unread: Set<String>
            ) throws(SQLite.Sync.Engine.Error) {
                var failures: [String: SQLite.Sync.Engine.Error] = [:]
                for column in row.writableBindings {
                    if case .null = column.binding, unread.contains(column.name) { continue }
                    let time = fieldTimes[column.name] ?? userModificationTime
                    func open(_ column: (name: String, binding: ISO.`9075`.Value)) throws(SQLite.Sync.Engine.Error) {
                        switch column.binding {
                        case .blob(let value):
                            try set(
                                bytes: value,
                                forKey: column.name,
                                at: time,
                                files: files
                            )

                        case .bool(let value):
                            set(value, forKey: column.name, at: time)

                        case .double(let value):
                            set(value, forKey: column.name, at: time)

                        case .timestamp(let value):
                            set(Date(value), forKey: column.name, at: time)

                        case .int(let value):
                            set(value, forKey: column.name, at: time)

                        case .null:
                            remove(forKey: column.name, at: time)

                        case .text(let value), .decimal(let value):
                            set(value, forKey: column.name, at: time)

                        case .json(let value):
                            set(
                                String(decoding: value, as: UTF8.self),
                                forKey: column.name,
                                at: time
                            )

                        case .uuid(let value):
                            set(String(value).lowercased(), forKey: column.name, at: time)

                        case .array:
                            throw .binding(ISO.`9075`.Value.Failure("SQLite has no array values"))

                        case .invalid(let failure):
                            throw .binding(failure)
                        }
                    }
                    do throws(SQLite.Sync.Engine.Error) {
                        try open(column)
                    } catch {
                        failures[column.name] = error
                    }
                }
                guard failures.isEmpty
                else {
                    throw SQLite.Sync.Engine.Error.unencodableColumns(recordName: recordID.recordName, failures)
                }
            }

            func update<T: SQL.Keyed.Table>(
                with other: CKRecord?,
                row: T,
                columnNames: inout [String],
                parentForeignKey: ForeignKey?,
                userModificationTime: Int64,
                fieldTimes: [String: Int64],
                files: some SQLite.Sync.Files
            ) throws(SQLite.Sync.Engine.Error) -> [String: Int64] {
                typealias EquatableCKRecordValueProtocol = CKRecordValueProtocol & Equatable

                var failures: [String: SQLite.Sync.Engine.Error] = [:]
                var superseded: [String: Int64] = [:]
                if let other {
                    self.userModificationTime = other.userModificationTime
                }
                for column in row.writableBindings {
                    func open(_ column: (name: String, binding: ISO.`9075`.Value)) {
                        let key = column.name
                        let serverTime = encryptedValues[at: key]
                        let localTime = fieldTimes[key] ?? userModificationTime
                        var didSet = false
                        if let other, other.encryptedValues[at: key] > serverTime {
                            let time = other.encryptedValues[at: key]
                            didSet =
                                if let value = other[key] as? CKAsset {
                                    set(asset: value, forKey: key, at: time, files: files)
                                } else if let value = other.encryptedValues[key] as? any EquatableCKRecordValueProtocol {
                                    set(value, forKey: key, at: time)
                                } else if other.encryptedValues[key] == nil {
                                    remove(forKey: key, at: time)
                                } else {
                                    false
                                }
                        }
                        var isRowValueModified: Bool {
                            guard let other else { return fieldTimes[key] != nil }
                            if let time = fieldTimes[key], time > other.encryptedValues[at: key] { return true }
                            switch column.binding {
                            case .blob(let value):
                                return other.encryptedValues[hash: key] != value.sha256

                            case .bool(let value):
                                return other.encryptedValues[key] != value

                            case .double(let value):
                                return other.encryptedValues[key] != value

                            case .timestamp(let value):
                                return other.encryptedValues[key] != Date(value)

                            case .int(let value):
                                return other.encryptedValues[key] != value

                            case .null:
                                return other.encryptedValues[key] != nil

                            case .text(let value), .decimal(let value):
                                return other.encryptedValues[key] != value

                            case .json(let value):
                                return other.encryptedValues[key] != String(decoding: value, as: UTF8.self)

                            case .uuid(let value):
                                return other.encryptedValues[key] != String(value).lowercased()

                            case .array:
                                failures[key] = .binding(ISO.`9075`.Value.Failure("SQLite has no array values"))
                                return false

                            case .invalid(let failure):
                                failures[key] = .binding(failure)
                                return false
                            }
                        }
                        if didSet || (isRowValueModified && localTime > serverTime) {
                            columnNames.removeAll(where: { $0 == key })
                            if didSet, let parentForeignKey, key == parentForeignKey.from {
                                self.parent = other?.parent
                            }
                        } else if let time = fieldTimes[key], serverTime > time {
                            superseded[key] = serverTime
                        }
                    }
                    open(column)
                }
                guard failures.isEmpty
                else {
                    throw SQLite.Sync.Engine.Error.unencodableColumns(recordName: recordID.recordName, failures)
                }
                return superseded
            }

            static func isConfirmed(archive bytes: [Byte]) -> Bool {
                // swift-linter:disable:next try optional
                // REASON: an archive that cannot be read says nothing about a lost change.
                guard let record: CKRecord = try? SQLite.Sync.Archive.record(bytes) else { return true }
                return record.recordChangeTag != nil || record._recordChangeTag != nil
            }

            package var userModificationTime: Int64 {
                get {
                    encryptedValues[Self.modification.key] as? Int64
                        ?? encryptedValues[Self.modification.legacy] as? Int64
                        ?? -1
                }
                set {
                    encryptedValues[Self.modification.key] = Swift.max(userModificationTime, newValue)
                }
            }

            package static let modification = (
                key: "\(String.sqliteCloudKitSchemaName)_userModificationTime",
                legacy: "swiftsqlite_icloud_userModificationTime"
            )
        }

        extension CKRecord {
            package var _recordChangeTag: Int? {
                get { self[#function] }
                set { self[#function] = newValue }
            }

            package var _modificationDate: Date? {
                get { modificationDate ?? self[#function] }
                set { self[#function] = newValue }
            }
        }
    #endif
#endif

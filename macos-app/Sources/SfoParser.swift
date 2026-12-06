import Foundation

enum SfoError: LocalizedError {
    case truncated
    case invalidHeader
    case outOfBounds

    var errorDescription: String? {
        switch self {
        case .truncated: return "param.sfo is truncated"
        case .invalidHeader: return "Invalid param.sfo header"
        case .outOfBounds: return "param.sfo entry is out of bounds"
        }
    }
}

struct SfoParser {
    static let expectedTitleId = "CUSA01159"
    static let maxEntries: UInt32 = 4096

    static func parse(_ data: Data) throws -> [String: String] {
        guard data.count >= 20 else { throw SfoError.truncated }
        let magic = data.subdata(in: 0..<4)
        guard magic == Data([0x00, 0x50, 0x53, 0x46]) else { throw SfoError.invalidHeader }

        let keyOffset = Int(readUInt32LE(data, at: 8))
        let dataOffset = Int(readUInt32LE(data, at: 12))
        let count = readUInt32LE(data, at: 16)
        guard count <= maxEntries else { throw SfoError.invalidHeader }

        let indexEnd = 20 + Int(count) * 16
        guard indexEnd <= keyOffset && keyOffset <= dataOffset && dataOffset <= data.count else {
            throw SfoError.invalidHeader
        }

        var values: [String: String] = [:]
        for i in 0..<Int(count) {
            let base = 20 + i * 16
            let keyAt = Int(readUInt16LE(data, at: base))
            let length = Int(readUInt32LE(data, at: base + 4))
            let valueAt = Int(readUInt32LE(data, at: base + 12))

            let keyStart = keyOffset + keyAt
            guard keyStart < dataOffset else { throw SfoError.outOfBounds }
            guard let keyNull = data[keyStart..<dataOffset].firstIndex(of: 0) else {
                throw SfoError.outOfBounds
            }
            let valueStart = dataOffset + valueAt
            let valueEnd = valueStart + length
            guard valueEnd <= data.count else { throw SfoError.outOfBounds }

            let key = String(decoding: data[keyStart..<keyNull], as: UTF8.self)
            let rawValue = data[valueStart..<valueEnd]
            let trimmed: Data
            if let zeroIdx = rawValue.firstIndex(of: 0) {
                trimmed = data[valueStart..<zeroIdx]
            } else {
                trimmed = rawValue
            }
            let value = String(decoding: trimmed, as: UTF8.self)
            values[key] = value
        }
        return values
    }

    static func readGameMeta(gameDir: URL) -> (titleId: String?, appVer: String?, title: String?) {
        let sfoPath = gameDir.appendingPathComponent("sce_sys/param.sfo")
        guard let data = try? Data(contentsOf: sfoPath),
              let values = try? parse(data) else {
            return (nil, nil, nil)
        }
        return (values["TITLE_ID"], values["APP_VER"], values["TITLE"])
    }

    static func scanDlcDirectory(_ folder: URL) -> [DlcRecord] {
        let fm = FileManager.default
        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: folder.path, isDirectory: &isDir), isDir.boolValue else {
            return []
        }
        guard let items = try? fm.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        let sorted = items.sorted {
            $0.lastPathComponent.localizedCaseInsensitiveCompare($1.lastPathComponent) == .orderedAscending
        }

        var records: [DlcRecord] = []
        for item in sorted {
            let sfoUrl = item.appendingPathComponent("sce_sys/param.sfo")
            guard fm.fileExists(atPath: sfoUrl.path) else { continue }
            do {
                let data = try Data(contentsOf: sfoUrl)
                let values = try parse(data)
                let contentId = values["CONTENT_ID"] ?? ""
                let titleId = values["TITLE_ID"] ?? ""
                let category = values["CATEGORY"] ?? ""

                if titleId != expectedTitleId {
                    records.append(DlcRecord(
                        folderName: item.lastPathComponent,
                        folderPath: item,
                        title: values["TITLE"] ?? "",
                        contentId: contentId,
                        label: "",
                        error: "Title mismatch (\(titleId.isEmpty ? "unknown" : titleId) != \(expectedTitleId))"
                    ))
                    continue
                }
                if category != "ac" || contentId.count <= 20 {
                    records.append(DlcRecord(
                        folderName: item.lastPathComponent,
                        folderPath: item,
                        title: values["TITLE"] ?? "",
                        contentId: contentId,
                        label: "",
                        error: "Not a Basara 4 add-on (category=\(category))"
                    ))
                    continue
                }
                let label = String(contentId.dropFirst(20))
                let validLabel = label.utf8.count == 16 && label.allSatisfy { ch in
                    ch.isASCII && (ch.isLetter || ch.isNumber || ch == "_")
                }
                if !validLabel {
                    records.append(DlcRecord(
                        folderName: item.lastPathComponent,
                        folderPath: item,
                        title: values["TITLE"] ?? "",
                        contentId: contentId,
                        label: label,
                        error: "Invalid entitlement label"
                    ))
                    continue
                }
                records.append(DlcRecord(
                    folderName: item.lastPathComponent,
                    folderPath: item,
                    title: (values["TITLE"]?.isEmpty == false ? values["TITLE"]! : label),
                    contentId: contentId,
                    label: label,
                    error: nil
                ))
            } catch {
                records.append(DlcRecord(
                    folderName: item.lastPathComponent,
                    folderPath: item,
                    title: "",
                    contentId: "",
                    label: "",
                    error: error.localizedDescription
                ))
            }
        }
        return records
    }

    private static func readUInt16LE(_ data: Data, at offset: Int) -> UInt16 {
        UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
    }

    private static func readUInt32LE(_ data: Data, at offset: Int) -> UInt32 {
        UInt32(data[offset])
            | (UInt32(data[offset + 1]) << 8)
            | (UInt32(data[offset + 2]) << 16)
            | (UInt32(data[offset + 3]) << 24)
    }
}

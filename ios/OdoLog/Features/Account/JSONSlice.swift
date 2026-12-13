import Foundation

/// JSON 최상위 객체에서 한 키의 값을 원래 바이트 그대로 잘라냄
/// 다시 직렬화하면 40.1 이 40.100000000000001 이 되어 서버의 소수 자릿수 검사에 걸림
nonisolated enum JSONSlice {
    static func topLevelValue(_ key: String, in data: Data) -> Data? {
        let bytes = [UInt8](data)
        var depth = 0
        var inString = false
        var escaped = false
        var stringStart = 0
        var lastKey: String?
        var valueStart: Int?

        for (i, byte) in bytes.enumerated() {
            if inString {
                if escaped {
                    escaped = false
                } else if byte == UInt8(ascii: "\\") {
                    escaped = true
                } else if byte == UInt8(ascii: "\"") {
                    inString = false
                    if depth == 1 && valueStart == nil {
                        lastKey = String(decoding: bytes[(stringStart + 1)..<i], as: UTF8.self)
                    }
                }
                continue
            }

            switch byte {
            case UInt8(ascii: "\""):
                inString = true
                stringStart = i
            case UInt8(ascii: "{"), UInt8(ascii: "["):
                depth += 1
            case UInt8(ascii: "}"), UInt8(ascii: "]"):
                if depth == 1, let start = valueStart {
                    return Data(bytes[start..<i])
                }
                depth -= 1
            case UInt8(ascii: ":") where depth == 1 && lastKey == key:
                valueStart = i + 1
            case UInt8(ascii: ",") where depth == 1:
                if let start = valueStart {
                    return Data(bytes[start..<i])
                }
                lastKey = nil
            default:
                break
            }
        }
        return nil
    }
}

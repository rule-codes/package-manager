#if !hasFeature(Embedded)
    internal import Byte
    internal import Version

    extension Package.Manifest {

        internal struct _ToolsVersionWire {
            let _version: Version.Tools
        }
    }

    extension Package.Manifest._ToolsVersionWire: Codable {

        private enum CodingKeys: Swift::String, CodingKey {
            case _version
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let string = try container.decode(Swift::String.self, forKey: ._version)
            var input = ArraySlice([Byte](utf8: string))
            let parsed: Version.Tools?
            do throws(Version.Tools.Parser.Error) {
                parsed = try Version.Tools.parser.parse(&input)
            } catch {
                parsed = nil
            }
            guard let parsed, input.isEmpty else {
                throw DecodingError.dataCorruptedError(
                    forKey: ._version,
                    in: container,
                    debugDescription: "Invalid tools-version string '\(string)'"
                )
            }
            _version = parsed
        }

        func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(_version.description, forKey: ._version)
        }
    }
#endif

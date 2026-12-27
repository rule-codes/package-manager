public import File_System
internal import Kernel
internal import MessagePack
internal import Package
public import Package_Manager_Model

extension Package.Build {

    // UNFROZEN: a record still being designed, which gains fields.
    public struct Plan: Sendable, Equatable {

        public let compiles: [Swift.String: Step]

        public let links: [Swift.String: Step]

        public let signatures: [Swift.String: Step]

        public init(commands: [[Swift.String]], directory: File.Directory) {
            var compiles: [Swift.String: Step] = [:]
            var links: [Swift.String: Step] = [:]
            var signatures: [Swift.String: Step] = [:]
            for command in commands {
                guard let first = command.first else { continue }
                if first == "builtin-SwiftDriver", command.count > 2, command[1] == "--" {
                    let arguments = Swift.Array(command.dropFirst(2))
                    let draft = Step(directory: directory, arguments: arguments)
                    guard let module = draft.value(after: "-module-name") else { continue }
                    compiles[module] = Step(
                        directory: draft.value(after: "-working-directory").flatMap(Self.path(of:)).map { File.Directory($0) }
                            ?? directory,
                        arguments: arguments
                    )
                } else if first == "codesign" || first.hasSuffix("/codesign"), command.count > 1, let signed = command.last {
                    signatures[signed] = Step(directory: directory, arguments: command)
                } else {
                    let step = Step(directory: directory, arguments: command)
                    guard let output = step.output else { continue }
                    links[output] = step
                }
            }
            self.compiles = compiles
            self.links = links
            self.signatures = signatures
        }
    }
}

extension Package.Build.Plan {

    public func replay(
        changed paths: [Swift.String],
        product: Package.Product.Name,
        timeout: Swift.Duration = .seconds(600)
    ) throws(Package.Build.Error) -> Package.Build.Replay {
        let started = ContinuousClock.now
        var sources: [Swift.String: Set<Swift.String>] = [:]
        for (module, step) in compiles {
            sources[module] = Self.sources(of: step)
        }
        var canonical: [Swift.String: Set<Swift.String>]?
        var modules: Set<Swift.String> = []
        for path in paths {
            let names = [path, Self.resolved(path)].compactMap { $0 }
            var holders = sources.filter { !$0.value.isDisjoint(with: names) }.keys.map { $0 }
            if holders.isEmpty {
                let resolved = canonical ?? sources.mapValues { Set($0.compactMap(Self.resolved)) }
                canonical = resolved
                holders = resolved.filter { !$0.value.isDisjoint(with: names) }.keys.map { $0 }
            }
            guard !holders.isEmpty else { return .refused(.unlisted(path: path)) }
            modules.formUnion(holders)
        }
        guard let output = self.output(of: product), let link = links[output] else {
            return .refused(.unlinked(product: product.underlying))
        }
        let ordered = compiles.filter { modules.contains($0.key) }.sorted { $0.key < $1.key }
        for (module, step) in ordered {
            let interface = step.value(after: "-emit-module-path")
            let before = interface.flatMap(Self.contents(named:))
            do throws(Package.Build.Error) {
                try step.run(timeout: timeout)
            } catch {
                guard case .failed(_, let termination, let stdout, let stderr) = error else { throw error }
                throw .compile(module: module, termination: termination, stdout: stdout, stderr: stderr)
            }
            let after = interface.flatMap(Self.contents(named:))
            guard before != nil, before == after else {
                return .refused(.interface(module: module))
            }
            if let merge = self.merge(of: step) {
                try merge.run(timeout: timeout)
            }
        }
        try link.run(timeout: timeout)
        try signatures[output]?.run(timeout: timeout)
        return .rebuilt(modules: ordered.map(\.key), product: output, duration: started.duration(to: ContinuousClock.now))
    }
}

extension Package.Build.Plan {

    internal func output(of product: Package.Product.Name) -> Swift.String? {
        links.keys.lazy
            .filter { output in
                guard let components = Self.path(of: output)?.components else { return false }
                return components.last.map(\.string) == product.underlying
                    && components.dropLast(2).last.map(\.string) == "Products"
            }
            .min()
    }

    internal func merge(of compile: Package.Build.Step) -> Package.Build.Step? {
        guard let map = compile.value(after: "-output-file-map") else { return nil }
        let directory = Self.path(of: map)?.parent
        return
            links.lazy
            .filter { _, step in step.links.map { Self.path(of: $0)?.parent == directory } ?? false }
            .min { $0.key < $1.key }?
            .value
    }

    internal static func path(of argument: Swift.String) -> File.Path? {
        do throws(File.Path.Error) {
            return try File.Path(argument)
        } catch {
            return nil
        }
    }

    internal static func resolved(_ argument: Swift.String) -> Swift.String? {
        guard let location = path(of: argument) else { return nil }
        do throws(File.System.Canonical.Error) {
            return try File.System.Canonical.resolve(location).string
        } catch {
            return nil
        }
    }

    internal static func sources(of step: Package.Build.Step) -> Set<Swift.String> {
        guard let list = step.list(".SwiftFileList"), let bytes = contents(named: list) else { return [] }
        let text = Swift.String(decoding: bytes, as: UTF8.self)
        var paths: Set<Swift.String> = []
        for line in text.split(whereSeparator: { $0 == "\n" || $0 == "\r\n" || $0 == "\r" }) {
            let path = unescaped(line)
            if !path.isEmpty { paths.insert(path) }
        }
        return paths
    }

    internal static func unescaped(_ line: Swift.Substring) -> Swift.String {
        var characters = line
        if characters.count >= 2, let quote = characters.first, quote == "\"" || quote == "'",
            characters.last == quote
        {
            characters = characters.dropFirst().dropLast()
        }
        #if os(Windows)
            return Swift.String(characters)
        #else
            var path = ""
            var escaped = false
            for character in characters {
                if escaped {
                    path.append(character)
                    escaped = false
                } else if character == "\\" {
                    escaped = true
                } else {
                    path.append(character)
                }
            }
            return path
        #endif
    }

    internal static func contents(named argument: Swift.String) -> [UInt8]? {
        path(of: argument).flatMap(contents(of:))
    }

    internal static func contents(of location: File.Path) -> [UInt8]? {
        do throws(Either<File.System.Read.Full.Error, Never>) {
            return try File(location).read.full { bytes in
                var contents = [UInt8]()
                contents.reserveCapacity(bytes.count)
                for index in bytes.indices {
                    contents.append(bytes[index].bitPattern)
                }
                return contents
            }
        } catch {
            return nil
        }
    }
}
extension Package.Build.Plan {

    public init?(
        product: Package.Product.Name,
        at directory: File.Directory,
        scratch: Swift.String? = nil,
        configuration: Package.Build.Configuration = .debug
    ) {
        let root: File.Directory
        do throws(Package.Manager.Error) {
            root = try Package.Manager.scratch(scratch, in: directory)
        } catch {
            return nil
        }
        let out = root / Package.Manager.Entry.out.component
        let intermediates = out / Package.Manager.Entry.intermediates.component
        let data = intermediates / Package.Manager.Entry.data.component
        let entries: [File.Directory.Entry]
        do throws(File.Directory.Contents.Error) {
            entries = try File.Directory.Contents.list(at: data)
        } catch {
            return nil
        }
        let history = (data / Package.Manager.Entry.history.component).path
        let used = Swift.String(decoding: Self.contents(of: history) ?? [], as: UTF8.self)
            .split(whereSeparator: \.isNewline)
            .map { $0 + ".xcbuilddata" }
        var latest: [Swift.String: Int] = [:]
        latest.reserveCapacity(used.count)
        for (position, name) in used.enumerated() {
            latest[Swift.String(name)] = position
        }
        let found = entries.compactMap { entry -> (path: File.Path, modified: Time.Instant, used: Int)? in
            guard let name = Swift.String(entry.name), name.hasSuffix(".xcbuilddata"),
                let path = entry.validPath
            else { return nil }
            let store = (File.Directory(path) / Package.Manager.Entry.store.component).path
            do throws(Kernel.File.Stats.Error) {
                return (store, try File(store).stat.info.times.modification, latest[name] ?? -1)
            } catch {
                return nil
            }
        }
        let stores = found.sorted { $0.used == $1.used ? $0.modified > $1.modified : $0.used > $1.used }
        for store in stores {
            guard let bytes = Self.contents(of: store.path),
                let commands = Self.commands(in: bytes.map { Byte(bitPattern: $0) })
            else { continue }
            let plan = Package.Build.Plan(commands: commands, directory: directory)
            guard let output = plan.output(of: product),
                Self.path(of: output)?.components.dropLast().last.map(\.string) == configuration.products.rawValue
            else { continue }
            self = plan
            return
        }
        return nil
    }
}

extension Package.Build.Plan {

    internal static func commands(in bytes: [Byte]) -> [[Swift.String]]? {
        var reader = MessagePack.Reader(bytes)
        var commands: [[Swift.String]] = []
        var pending: MessagePack.Token?
        do throws(MessagePack.Error) {
            while true {
                let current: MessagePack.Token
                if let token = pending {
                    current = token
                    pending = nil
                } else if let token = try reader.next() {
                    current = token
                } else {
                    break
                }
                guard case .array(let count) = current, count >= 2 else { continue }
                var strings: [Swift.String] = []
                while strings.count < Int(count), let token = try reader.next() {
                    guard case .string(let range) = token else {
                        pending = token
                        break
                    }
                    strings.append(text(range, of: reader))
                }
                guard pending == nil, strings.count == Int(count) else { continue }
                if strings.first == "builtin-SwiftDriver" {
                    commands.append(strings)
                    continue
                }
                guard strings.first == "Ld" || strings.first == "CodeSign" else { continue }
                var header = try reader.next()
                while case .string = header {
                    header = try reader.next()
                }
                guard case .array(let total) = header else {
                    pending = header
                    continue
                }
                var arguments: [Swift.String] = []
                elements: while arguments.count < Int(total), let token = try reader.next() {
                    guard token == .array(count: 2) else {
                        pending = token
                        break
                    }
                    while let token = try reader.next() {
                        switch token {
                        case .signed, .unsigned:
                            continue

                        case .binary(let range):
                            arguments.append(text(range, of: reader))
                            continue elements

                        default:
                            pending = token
                            break elements
                        }
                    }
                }
                if pending == nil, arguments.count == Int(total), !arguments.isEmpty {
                    commands.append(arguments)
                }
            }
        } catch {
            return nil
        }
        return commands
    }

    private static func text(_ range: Swift.Range<Swift.Int>, of reader: MessagePack.Reader) -> Swift.String {
        let bytes = reader.bytes.dropFirst(max(0, range.lowerBound)).prefix(range.count)
        return Swift.String(decoding: bytes.lazy.map(\.bitPattern), as: UTF8.self)
    }
}

extension Package.Build.Plan: Swift.Hashable {}

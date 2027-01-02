#if SwiftSyntax
    internal import Package_Registry
    internal import Path
    internal import SwiftParser
    internal import SwiftSyntax

    extension Package.Manifest.Published {
        struct Writing {
            private let source: Swift::String
            private let calls: [Package.Manifest.Call]
            private let package: Package.Manifest.Call
            private let declaration: Package.Manifest.Declaration
            private let reader: Package.Manifest.Reader
            private var wanted: [Swift::String] = []
            private var staying: Swift::Set<Swift::String> = []
            private var packages: Swift::Set<Swift::String> = []
            private var ids: [Swift::String: Package.Registry.Identifier] = [:]
            private var edits: [(range: Swift::Range<AbsolutePosition>, text: Swift::String)] = []
            private(set) var folders: [Folder] = []

            init(_ source: Swift::String) throws(Error) {
                let tree = Parser.parse(source: source)
                calls = Package.Manifest.Call.all(in: tree)
                let packages = calls.filter(\.isPackage)
                guard packages.count == 1, let package = packages.first else { throw .unread(shape: "\(packages.count) packages") }
                self.source = source
                self.package = package
                declaration = Package.Manifest.Declaration(tree: tree)
                reader = Package.Manifest.Reader(of: tree)
                if let shape = declaration.unhandledSourceShape { throw .unread(shape: shape) }
            }
        }
    }

    extension Package.Manifest.Published.Writing {
        mutating func products() throws(Package.Manifest.Published.Error) {
            for product in try Self.elements("products", of: package) {
                guard let targets = product.call.elements("targets") else { throw Self.unread(product.call.syntax) }
                for target in targets { wanted.append(try text(target)) }
            }
        }

        mutating func targets() throws(Package.Manifest.Published.Error) {
            var targets: [(name: Swift::String, element: Element)] = []
            for element in try Self.elements("targets", of: package) { targets.append((try name(of: element.call), element)) }
            while let name = wanted.popLast() {
                guard let target = targets.first(where: { $0.name == name }), staying.insert(name).inserted else { continue }
                try follow(name, target.element.call)
            }
            for (name, element) in targets {
                let stays = staying.contains(name)
                folders.append(.init(parts: Package.Manifest.Published.Folder.parts(of: try folder(of: name, element.call)), stays: stays))
                if !stays { remove(element.syntax) }
            }
        }

        private mutating func follow(_ name: Swift::String, _ target: Package.Manifest.Call) throws(Package.Manifest.Published.Error) {
            for edge in declaration.target(named: name)?.edges ?? [] {
                switch edge.reference {
                case .target(let target): wanted.append(target)
                case .product(_, let package): packages.insert(package.lowercased())
                }
            }
            for plugin in try Self.elements("plugins", of: target) {
                if let package = plugin.call.argument("package") {
                    packages.insert(try text(package).lowercased())
                } else {
                    wanted.append(try self.name(of: plugin.call))
                }
            }
        }

        private func folder(of name: Swift::String, _ target: Package.Manifest.Call) throws(Package.Manifest.Published.Error) -> Path::Path {
            let stated = declaration.target(named: name)
            guard let folder = stated?.folder, target.argument("path") == nil || stated?.path != nil else { throw Self.unread(target.syntax) }
            return folder
        }

        mutating func dependencies(
            _ place: (Package.Manifest.Declaration.Dependency.Address) -> (id: Package.Registry.Identifier, requirement: Package.Requirement)?
        ) throws(Package.Manifest.Published.Error) {
            for (element, call) in try Self.elements("dependencies", of: package) {
                guard let address = reader.address(of: call) else { throw Self.unread(call.syntax) }
                let names = Swift::Set([address.identity, call.argument("name").flatMap(reader.text)?.lowercased()].compactMap(\.self))
                if names.isDisjoint(with: packages) {
                    remove(element)
                } else if let (id, requirement) = place(address) {
                    guard let argument = requirement.argument else { throw .unversioned(dependency: call.syntax.trimmedDescription) }
                    for name in names { ids[name] = id }
                    let traits = call.argument("traits").map { ", traits: \($0.trimmedDescription)" } ?? ""
                    write("id: \"\(id)\", \(argument)\(traits)", over: call.syntax.arguments)
                } else {
                    guard call.requirement?.value?.argument != nil else { throw .unversioned(dependency: call.syntax.trimmedDescription) }
                }
            }
        }

        mutating func references() throws(Package.Manifest.Published.Error) {
            var written: Swift::Set<AbsolutePosition> = []
            for call in calls where ["product", "plugin"].contains(call.factory) {
                guard let package = call.argument("package"), let text = reader.text(package), let id = ids[text.lowercased()] else { continue }
                write("\"\(id)\"", over: package)
                written.insert(call.syntax.positionAfterSkippingLeadingTrivia)
            }
            for target in declaration.targets where staying.contains(target.name) {
                for edge in target.edges {
                    guard case .product(let name, let package) = edge.reference, name == package, ids[name.lowercased()] != nil else { continue }
                    guard written.contains(edge.position) else { throw .unread(shape: "the product '\(name)', whose package is not named") }
                }
            }
        }
    }

    extension Package.Manifest.Published.Writing {
        private typealias Element = (syntax: ArrayElementSyntax, call: Package.Manifest.Call)

        private static func elements(_ label: Swift::String, of call: Package.Manifest.Call) throws(Package.Manifest.Published.Error) -> [Element] {
            guard let argument = call.argument(label) else { return [] }
            guard let array = argument.as(ArrayExprSyntax.self) else { throw unread(argument) }
            return try array.elements.map { element throws(Package.Manifest.Published.Error) in
                guard let call = Package.Manifest.Call(element.expression) else { throw unread(element.expression) }
                return (element, call)
            }
        }

        private static func unread(_ syntax: some SyntaxProtocol) -> Package.Manifest.Published.Error { .unread(shape: syntax.trimmedDescription) }

        private func text(_ expression: ExprSyntax) throws(Package.Manifest.Published.Error) -> Swift::String {
            guard let text = reader.text(expression) else { throw Self.unread(expression) }
            return text
        }

        private func name(of call: Package.Manifest.Call) throws(Package.Manifest.Published.Error) -> Swift::String {
            guard let name = call.argument("name") else { throw Self.unread(call.syntax) }
            return try text(name)
        }

        private mutating func write(_ text: Swift::String, over syntax: some SyntaxProtocol) {
            edits.append((syntax.positionAfterSkippingLeadingTrivia..<syntax.endPositionBeforeTrailingTrivia, text))
        }

        private mutating func remove(_ element: ArrayElementSyntax) {
            edits.append((element.position..<element.endPosition, ""))
        }

        var text: Swift::String {
            var (text, rest, place) = ("", source.utf8[...], AbsolutePosition(utf8Offset: 0))
            for edit in edits.sorted(by: { $0.range.lowerBound < $1.range.lowerBound }) where edit.range.lowerBound >= place {
                let kept = rest.prefix(edit.range.lowerBound.utf8Offset - place.utf8Offset)
                text += Swift::String(Swift::Substring(kept)) + edit.text
                rest = rest.dropFirst(edit.range.upperBound.utf8Offset - place.utf8Offset)
                place = edit.range.upperBound
            }
            return text + Swift::String(Swift::Substring(rest))
        }
    }
#endif

#if SwiftSyntax
    import SwiftParser
    import SwiftSyntax
    import Testing

    import Package_Manager_Syntax

    @Suite struct `Package.Manifest.Reader Tests` {
        static let file = Parser.parse(
            source: """
                extension String {
                    static let byte = "Byte"
                    static var core: Self { byte.core }
                    static var text: Self { .byte + " " + "Text" }
                    static let loop: Self = .loop
                    static let first = "First", second = "Second"
                    static var computed: Self { let a = "A"; return a }
                    static var written: Self { get { "Written" } }
                    static func called() -> Self { "Called" }
                    static let (left, right) = ("Left", "Right")
                    static var bare: Self
                    var core: Self { self + " Core" }
                    var spin: Self { self.spin }
                }
                #if os(Linux)
                    extension Swift.String { static let system = "Linux" }
                #else
                    extension Swift.String { static let other = "Other" }
                #endif
                #if DEBUG
                #endif
                extension Int { static let one = "One" }
                extension Target.Dependency {
                    static let byte: Self = .product(name: "Byte", package: "byte")
                    static let alias: Self = .byte
                    static let a: Self = .b
                    static let b: Self = .a
                }
                """
        )

        static func expression(_ text: Swift::String) throws -> ExprSyntax {
            try #require(Parser.parse(source: text).statements.first?.item.as(ExprSyntax.self))
        }

        static func text(_ expression: Swift::String) throws -> Swift::String? {
            Package.Manifest.Reader(of: file).text(try Self.expression(expression))
        }

        @Test(arguments: [
            ("\"Plain\"", "Plain"),
            (".byte", "Byte"),
            (".text", "Byte Text"),
            (".byte.core", "Byte Core"),
            ("\"Sample\".core", "Sample Core"),
            ("\"A\" + \"B\" + \"C\"", "ABC"),
            (".first", "First"),
            (".second", "Second"),
            (".system", "Linux"),
            (".other", "Other"),
        ])
        func `a text is read through the accessors of the manifest`(expression: Swift::String, text: Swift::String) throws {
            #expect(try Self.text(expression) == text)
        }

        @Test(arguments: [
            "\"\\(name)\"", ".absent", ".absent.core", "\"Sample\".absent", ".loop", "\"Sample\".spin", "\"A\" - \"B\"", "\"A\" + name", "name", "self", ".computed", ".written",
            ".called", ".left", ".bare", ".one",
        ])
        func `what the manifest does not state as a text is no text`(expression: Swift::String) throws {
            #expect(try Self.text(expression) == nil)
        }

        static func shape(_ expression: ExprSyntax, after earlier: Swift::String? = nil) -> (text: Swift::String?, shape: Swift::String?) {
            var shape = earlier
            let text = Package.Manifest.Reader(of: file).text(expression, unhandled: &shape)
            return (text, shape)
        }

        @Test(arguments: [
            (".absent", "unresolved manifest string accessor 'absent'"),
            ("\"Sample\".absent", "unresolved manifest string accessor 'absent'"),
            ("\"A\" - \"B\"", "unsupported manifest string expression '\"A\" - \"B\"'"),
            ("name", "unsupported manifest string expression 'name'"),
        ])
        func `the first shape that cannot be read is named`(expression: Swift::String, shape: Swift::String) throws {
            #expect(try Self.shape(Self.expression(expression)).shape == shape)
            #expect(try Self.shape(Self.expression(expression), after: "earlier").shape == "earlier")
        }

        @Test(arguments: [("+", ".byte", "AByte"), ("-", ".byte", nil), ("+", "name", nil)] as [(Swift::String, Swift::String, Swift::String?)])
        func `a sum that was folded into one operator reads as the unfolded one`(sign: Swift::String, right: Swift::String, text: Swift::String?) throws {
            let sum = InfixOperatorExprSyntax(
                leftOperand: try Self.expression("\"A\""),
                operator: BinaryOperatorExprSyntax(operator: .binaryOperator(sign)),
                rightOperand: try Self.expression(right)
            )
            #expect(Self.shape(ExprSyntax(sum)).text == text)
        }

        @Test func `an address is read through an accessor, which the call alone does not follow`() throws {
            let call = try #require(Package.Manifest.Call(try Self.expression(".package(path: .byte)")))
            #expect(call.address == nil)
            #expect(Package.Manifest.Reader(of: Self.file).address(of: call) == .path("Byte"))
        }

        @Test(arguments: [(".alias", ".product(name: \"Byte\", package: \"byte\")"), (".absent", ".absent"), ("Other.alias", "Other.alias"), (".a", ".a")])
        func `a dependency is followed through its accessors to the call that states it`(stated: Swift::String, found: Swift::String) throws {
            #expect(Package.Manifest.Reader(of: Self.file).dependency(try Self.expression(stated)).trimmedDescription == found)
        }

        @Test(arguments: [
            ("let package = Package(targets: [.target(name: \"A\", dependencies: [.target(name: \"B\")])])", [false, false, true]),
            ("let shared: [Target.Dependency] = [.target(name: \"B\")]", [true]),
            ("let shared: Target.Dependency = .target(name: \"B\")", [true]),
            ("let shared: [Target] = [.target(name: \"B\")]", [false]),
            ("extension Target.Dependency { static let b = Self.target(name: \"B\") }", [true]),
            ("extension Target { static let b = Self.target(name: \"B\") }", [false]),
        ])
        func `a call is a dependency where a list, a type or an extension of dependencies holds it`(source: Swift::String, dependencies: [Swift::Bool]) {
            #expect(Package.Manifest.Call.all(in: Parser.parse(source: source)).map(\.isDependency) == dependencies)
        }
    }
#endif

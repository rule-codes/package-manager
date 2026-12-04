extension Package.Manager {

    /// What `unedit(_:at:changes:timeout:)` does when the edited checkout has uncommitted or unpushed changes.
    public enum Changes: Swift.Sendable, Swift.Hashable {

        /// The changes are kept: SwiftPM refuses to unedit (`swift package unedit`).
        case kept

        /// The changes are discarded from the build: SwiftPM unedits all the same (`swift package unedit --force`).
        case discarded
    }
}

@inlinable
public func ..< (
    lower: Version.Semantic,
    upper: Version.Semantic
) -> Package.Requirement {
    .range(
        Version.Range(
            lower: .inclusive(lower),
            upper: .exclusive(upper)
        )
    )
}

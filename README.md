# package-manager

Use this package when a tool needs to ask SwiftPM about a package on disk, or to rewrite the dependency clauses in a Package.swift.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/package-manager", branch: "main")`
- `.product(name: "Package Manager", package: "package-manager")`
- `.product(name: "Package Manager Model", package: "package-manager")`

Module `Async` here has the same name as the one of vapor/core; to use both, write:

`.product(name: "Async", package: "core", moduleAliases: ["Async": "VaporAsync"])`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Lazy` here has the same name as the one of guillermomuntaner/Burritos; to use both, write:

`.product(name: "Burritos", package: "Burritos", moduleAliases: ["Lazy": "BurritosLazy"])`

Module `Path` here has the same name as the one of mxcl/path.swift; to use both, write:

`.product(name: "Path", package: "path.swift", moduleAliases: ["Path": "MXPath"])`

Module `Path` here has the same name as the one of mxcl/swift-sh, and no alias is known to build both into one app.

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

Module `XML` here has the same name as the one of apple/swift-mmio, and no alias is known to build both into one app.

## Products

- `Package Manager` (library)
- `Package Manager Model` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Package_Manager

- `Package.Build` (enum)
- `Package.Build.Configuration` (enum)
- `Package.Build.Error` (enum)
- `Package.Build.Plan` (struct)
- `Package.Build.Replay` (enum)
- `Package.Build.Replay.Refusal` (enum)
- `Package.Build.Retention` (struct)
- `Package.Build.Retention.Keep` (enum)
- `Package.Build.Retention.Verdict` (enum)
- `Package.Build.Step` (struct)
- `Package.Manager` (struct)
- `Package.Manager.Catalog` (struct)
- `Package.Manager.Changes` (enum)
- `Package.Manager.Error` (enum)
- `Package.Manager.Materialized` (struct)
- `Package.Manifest.Clause` (struct)
- `Package.Manifest.Clause.Declared` (struct)
- `Package.Manifest.Dependency` (enum)
- `Package.Manifest.Dependency.Location` (struct)
- `Package.Manifest.Dependency.Repository` (struct)
- `Package.Manifest.Identity` (enum)
- `Package.Manifest.Identity.Conflict` (enum)
- `Package.Manifest.Identity.Conflict.Disposition` (enum)
- `Package.Manifest.Identity.Conflict.Entry` (struct)
- `Package.Manifest.Identity.Conflict.Error` (enum)
- `Package.Manifest.Identity.Conflict.Finding` (struct)
- `Package.Manifest.Identity.Conflict.Source` (enum)
- `Package.Manifest.Redirection` (enum)
- `Package.Manifest.Redirection.Error` (enum)
- `Package.Manifest.Redirection.Rewrite` (struct)
- `Package.Manifest.Source` (enum)
- `Package.Resolved.Error` (enum)

### Package_Manager_Model

- `Package.Command` (struct)
- `Package.Dependency` (struct)
- `Package.Dependency.Declaration` (enum)
- `Package.Dependency.Declaration.Parser` (struct)
- `Package.Dependency.Declaration.Parser.Error` (enum)
- `Package.Dependency.Evaluation` (struct)
- `Package.Dependency.Evaluation.Identity` (typealias)
- `Package.Dependency.Evaluation.Source` (enum)
- `Package.Dependency.Evaluation.Source.Location` (enum)
- `Package.Dependency.Evaluation.Trait` (struct)
- `Package.Dependency.Source` (enum)
- `Package.Dependency.Source.Kind` (enum)
- `Package.Identity` (struct)
- `Package.Manifest` (struct)
- `Package.Manifest.Condition` (struct)
- `Package.Manifest.Evaluation` (struct)
- `Package.Manifest.Product` (struct)
- `Package.Manifest.Product.Kind` (enum)
- `Package.Manifest.Product.Linkage` (enum)
- `Package.Manifest.Target` (struct)
- `Package.Manifest.Target.Dependency` (enum)
- `Package.Manifest.Target.Kind` (enum)
- `Package.Manifest.Trait` (struct)
- `Package.Platform` (enum)
- `Package.Platform.Deployment` (struct)
- `Package.Requirement` (enum)
- `Package.Resolution` (struct)
- `Package.Resolution.Checkout` (struct)
- `Package.Resolution.Checkout.Pin` (enum)
- `Package.Resolution.Dependency` (struct)
- `Package.Resolution.Dependency.State` (enum)
- `Package.Resolution.Dependency.Superseded` (struct)
- `Package.Resolution.Reference` (struct)
- `Package.Resolution.Reference.Identity` (typealias)
- `Package.Resolution.Reference.Kind` (enum)
- `Package.Resolved` (struct)
- `Package.Resolved.Pin` (struct)
- `Package.Resolved.Pin.State` (struct)
- `Package.SDK` (enum)
- `Package.SDK.ID` (struct)
- `Package.SDK.ID.Error` (enum)

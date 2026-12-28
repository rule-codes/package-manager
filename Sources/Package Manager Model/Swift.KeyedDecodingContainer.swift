#if !hasFeature(Embedded)
    extension Swift::KeyedDecodingContainer {

        internal func value<Value: Swift::Decodable>(_ key: Key) throws -> Value? {
            try decodeIfPresent(Value.self, forKey: key)
        }

        internal func text(_ key: Key) throws -> Swift::String? {
            try decodeIfPresent(Swift::String.self, forKey: key)
        }

        internal func record(_ key: Key) throws -> Swift::KeyedDecodingContainer<Key> {
            try nestedContainer(keyedBy: Key.self, forKey: key)
        }

        internal func list(_ key: Key) throws -> any Swift::UnkeyedDecodingContainer {
            try nestedUnkeyedContainer(forKey: key)
        }
    }
#endif

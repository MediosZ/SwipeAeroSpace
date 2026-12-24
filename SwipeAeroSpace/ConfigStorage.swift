import SwiftUI

/// Preserves AppStorage's bindings and updates for settings absent from the file.
@propertyWrapper
struct ConfigStorage<Value>: DynamicProperty {
    @AppStorage private var savedValue: Value
    private let key: String
    private let minimum: Double?
    @ObservedObject private var configuration: Configuration

    private init(key: String, storage: AppStorage<Value>, minimum: Double? = nil,
                 configuration: Configuration) {
        self.key = key
        self.minimum = minimum
        self._savedValue = storage
        self.configuration = configuration
    }

    private func clamped(_ value: Double) -> Double {
        guard let minimum else { return value }
        guard value.isFinite else { return minimum }
        return max(value, minimum)
    }

    var wrappedValue: Value {
        get {
            let value = configuration.values[key] as? Value ?? savedValue
            if Value.self == Double.self, let double = value as? Double {
                return (clamped(double) as? Value) ?? value
            }
            return value
        }
        nonmutating set {
            guard configuration.values[key] == nil else { return }
            if Value.self == Double.self, let double = newValue as? Double {
                savedValue = (clamped(double) as? Value) ?? newValue
            } else {
                savedValue = newValue
            }
        }
    }

    var projectedValue: Binding<Value> {
        Binding(get: { wrappedValue }, set: { wrappedValue = $0 })
    }
}

extension ConfigStorage where Value == Bool {
    init(wrappedValue: Bool, _ key: String, store: UserDefaults? = nil,
         configuration: Configuration = .shared) {
        self.init(key: key, storage: AppStorage(wrappedValue: wrappedValue, key, store: store),
                  configuration: configuration)
    }
}

extension ConfigStorage where Value == Double {
    init(wrappedValue: Double, _ key: String, minimum: Double? = nil, store: UserDefaults? = nil,
         configuration: Configuration = .shared) {
        self.init(key: key, storage: AppStorage(wrappedValue: wrappedValue, key, store: store),
                  minimum: minimum, configuration: configuration)
    }
}

extension ConfigStorage where Value == Int {
    init(wrappedValue: Int, _ key: String, store: UserDefaults? = nil,
         configuration: Configuration = .shared) {
        self.init(key: key, storage: AppStorage(wrappedValue: wrappedValue, key, store: store),
                  configuration: configuration)
    }
}

extension ConfigStorage where Value == String {
    init(wrappedValue: String, _ key: String, store: UserDefaults? = nil,
         configuration: Configuration = .shared) {
        self.init(key: key, storage: AppStorage(wrappedValue: wrappedValue, key, store: store),
                  configuration: configuration)
    }
}

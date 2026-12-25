#if SQL
    internal import ISO_9075_3
    internal import SQLite_SQL
    internal import Synchronization

    extension SQLite.Subscription {
        struct Publication: SQLite.Settlement {
            let subscription: SQLite.Subscription<Value>
            let published: Published
            let number: Int
            let element: Element

        }
    }

    extension SQLite.Subscription.Publication {
        var isolation: any Actor { subscription.isolation }

        var isAwaited: Bool {
            if case .waiter = published { true } else { false }
        }

        nonisolated(nonsending) func settle() async {
            await subscription.settle(published, number, element, on: subscription.isolation)
        }

        func deliver() {
            if case .waiter(let waiter) = published {
                waiter.resume(returning: subscription.isGone ? nil : SQLite.Subscription<Value>.Delivery(number: number, element: element))
            }
        }
    }
#endif

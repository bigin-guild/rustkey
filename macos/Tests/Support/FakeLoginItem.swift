import Foundation

final class FakeLoginItem {
    var status: LoginItemStatus = .off
    var statusAfterRegister: LoginItemStatus = .enabled
    var refuseRegister = false
    var refuseUnregister = false
    var registers = 0
    var unregisters = 0

    struct Refused: Error {}

    var item: LoginItem {
        LoginItem(
            status: { self.status },
            register: {
                if self.refuseRegister {
                    throw Refused()
                }
                self.registers += 1
                self.status = self.statusAfterRegister
            },
            unregister: {
                if self.refuseUnregister {
                    throw Refused()
                }
                self.unregisters += 1
                self.status = .off
            }
        )
    }
}

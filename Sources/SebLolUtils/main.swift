import Darwin
import Foundation
import SebLolUtilsCore
import SebLolUtilsSystem
import SwiftUI

// A copy started by `FreshProcessPermissionReader` only prints its permission reads and exits, before any app code
// runs: no single-instance guard, no menu bar item, no recovery.
if CommandLine.arguments.contains(PermissionProbe.commandLineFlag) {
    FileHandle.standardOutput.write(Data((TCCPermissionService.checkOutput + "\n").utf8))
    exit(0)
}
SebLolUtilsApp.main()

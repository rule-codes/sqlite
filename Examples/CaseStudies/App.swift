import SQLiteData
import SwiftUI

@main
struct CaseStudiesApp: App {
}

extension CaseStudiesApp {
    var body: some Scene {
        WindowGroup {
            Form {
                Text(
                    """
                    Open the preview in each case study file to run a case study.
                    """
                )
            }
        }
    }
}

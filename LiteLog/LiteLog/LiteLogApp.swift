import SwiftUI
import CoreData

@main
struct LiteLogApp: App {
    @StateObject private var settingsManager = SettingsManager.shared
    @StateObject private var proStore = ProEntitlementStore.shared
    @StateObject private var router = AppRouter()

    @Environment(\.scenePhase) private var scenePhase

    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settingsManager)
                .environmentObject(proStore)
                .environmentObject(router)
                .environment(\.managedObjectContext, persistenceController.viewContext)
                .onAppear {
                    LegacyLocalDataCleanup.runIfNeeded()
                    settingsManager.performStartupMaintenance()
                    settingsManager.setContext(persistenceController.viewContext)
                    WidgetSnapshotPublisher.shared.start(
                        context: persistenceController.viewContext,
                        settingsManager: settingsManager
                    )
                    ICloudBackupManager.shared.refreshAvailability()
                }
                .onOpenURL { url in
                    router.open(url)
                }
                .onChange(of: scenePhase) { phase in
                    if phase == .background {
                        persistenceController.saveContext()
                        Task {
                            try? await ICloudBackupManager.shared.backup(
                                context: persistenceController.viewContext,
                                settings: settingsManager
                            )
                        }
                    } else if phase == .active {
                        WidgetSnapshotPublisher.shared.refresh()
                        Task {
                            await proStore.refreshEntitlements()
                            await ICloudBackupManager.shared.refreshAvailabilityWithRetry()
                        }
                    }
                }
        }
    }
}

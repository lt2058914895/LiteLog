//
//  ContentView.swift
//  LiteLog
//
//  Created by lt on 2026/5/11.
//


import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var router: AppRouter

    var body: some View {
        if UIDevice.current.userInterfaceIdiom == .pad {
            iPadLayout(selectedTab: $router.selectedTab)
        } else {
            iPhoneLayout(selectedTab: $router.selectedTab)
        }
    }
}

struct iPadLayout: View {
    @EnvironmentObject private var router: AppRouter
    @Binding var selectedTab: Int

    var body: some View {
        NavigationSplitView {
            List {
                SidebarButton(
                    title: NSLocalizedString("tab.home", comment: ""),
                    systemImage: "house.fill",
                    isSelected: selectedTab == 0,
                    action: { selectedTab = 0 }
                )
                SidebarButton(
                    title: NSLocalizedString("tab.statistics", comment: ""),
                    systemImage: "chart.bar.fill",
                    isSelected: selectedTab == 1,
                    action: { selectedTab = 1 }
                )
                SidebarButton(
                    title: NSLocalizedString("tab.record", comment: ""),
                    systemImage: "plus.circle.fill",
                    isSelected: selectedTab == 2,
                    action: { selectedTab = 2 }
                )
                SidebarButton(
                    title: NSLocalizedString("tab.settings", comment: ""),
                    systemImage: "gearshape.fill",
                    isSelected: selectedTab == 3,
                    action: { selectedTab = 3 }
                )
            }
            .navigationTitle(NSLocalizedString("app.name", comment: ""))
            .tint(.primaryBlue)
        } detail: {
            switch selectedTab {
            case 0:
                HomeView()
                    .id(router.homeNavigationResetToken)
            case 1:
                StatisticsView()
            case 2:
                RecordView()
            case 3:
                SettingsView()
            default:
                HomeView()
            }
        }
    }
}

struct SidebarButton: View {
    let title: String
    let systemImage: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .foregroundColor(isSelected ? .primaryBlue : .secondary)
                Text(title)
                    .foregroundColor(isSelected ? .primaryBlue : .primary)
                Spacer()
            }
        }
        .listRowBackground(isSelected ? Color.primaryBlue.opacity(0.1) : Color.clear)
    }
}

struct iPhoneLayout: View {
    @EnvironmentObject private var router: AppRouter
    @Binding var selectedTab: Int

    var body: some View {
        TabView(selection: $selectedTab) {
            LazyTabContent(tab: 0, selectedTab: $selectedTab) {
                HomeView()
                    .id(router.homeNavigationResetToken)
            }
                .tabItem {
                    Label(NSLocalizedString("tab.home", comment: ""), systemImage: "house.fill")
                }
                .tag(0)

            LazyTabContent(tab: 1, selectedTab: $selectedTab) {
                StatisticsView()
            }
                .tabItem {
                    Label(NSLocalizedString("tab.statistics", comment: ""), systemImage: "chart.bar.fill")
                }
                .tag(1)

            LazyTabContent(tab: 2, selectedTab: $selectedTab) {
                RecordView()
            }
                .tabItem {
                    Label(NSLocalizedString("tab.record", comment: ""), systemImage: "plus.circle.fill")
                }
                .tag(2)

            LazyTabContent(tab: 3, selectedTab: $selectedTab) {
                SettingsView()
            }
                .tabItem {
                    Label(NSLocalizedString("tab.settings", comment: ""), systemImage: "gearshape.fill")
                }
                .tag(3)
        }
        .tint(.primaryBlue)
    }
}

private struct LazyTabContent<Content: View>: View {
    let tab: Int
    @Binding var selectedTab: Int
    let content: () -> Content
    @State private var hasLoaded = false

    init(
        tab: Int,
        selectedTab: Binding<Int>,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.tab = tab
        self._selectedTab = selectedTab
        self.content = content
    }

    var body: some View {
        Group {
            if hasLoaded {
                content()
            } else {
                Color.clear
            }
        }
        .onAppear {
            if selectedTab == tab {
                hasLoaded = true
            }
        }
        .onChange(of: selectedTab) { newValue in
            if newValue == tab {
                hasLoaded = true
            }
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(AppRouter())
    }
}

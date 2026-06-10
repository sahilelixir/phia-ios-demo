import SwiftUI
import UIKit

struct MainTabView: View {
    @State private var viewModel = HomeViewModel()

    init() {
        let selected = UIColor(red: 0.09, green: 0.09, blue: 0.09, alpha: 1)
        let unselected = UIColor(red: 0.58, green: 0.58, blue: 0.58, alpha: 1)
        UITabBar.appearance().tintColor = selected
        UITabBar.appearance().unselectedItemTintColor = unselected
    }

    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                PhiaHomeView(viewModel: viewModel)
            }

            Tab("Search", systemImage: "magnifyingglass") {
                PlaceholderTab(
                    title: "Search",
                    subtitle: "Search for items across 220,000+ stores",
                    systemImage: "magnifyingglass"
                )
            }

            Tab("Cart", systemImage: "cart") {
                PlaceholderTab(
                    title: "Cart",
                    subtitle: "Your saved carts and deals",
                    systemImage: "cart"
                )
            }

            Tab("Profile", systemImage: "person.crop.circle") {
                PlaceholderTab(
                    title: "Profile",
                    subtitle: "Account and preferences",
                    systemImage: "person.crop.circle"
                )
            }
        }
        .tint(PhiaTheme.tabSelected)
    }
}

private struct PlaceholderTab: View {
    let title: String
    let subtitle: String
    let systemImage: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 36))
                .foregroundStyle(PhiaTheme.secondaryText)
            Text(title)
                .font(.phiaSectionTitle)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(PhiaTheme.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PhiaTheme.background)
    }
}

import SwiftUI

struct PhiaTopBar: View {
    @Binding var searchText: String

    var body: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                PhiaLogoView()

                searchField

                notificationButton
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: PhiaTheme.barIconSize, weight: .medium))
                .foregroundStyle(PhiaTheme.secondaryText)
                .frame(width: PhiaTheme.barIconSize, height: PhiaTheme.barIconSize)

            TextField("Search for items...", text: $searchText)
                .font(.system(size: 15))
                .textFieldStyle(.plain)
                .submitLabel(.search)

            Image(systemName: "camera")
                .font(.system(size: PhiaTheme.barIconSize, weight: .medium))
                .foregroundStyle(PhiaTheme.primaryText)
                .frame(width: PhiaTheme.barIconSize, height: PhiaTheme.barIconSize)
        }
        .padding(.horizontal, 12)
        .frame(height: PhiaTheme.barControlHeight)
        .glassEffect(in: .capsule)
    }

    private var notificationButton: some View {
        Button(action: {}) {
            Image(systemName: "bell")
                .font(.system(size: PhiaTheme.barIconSize, weight: .medium))
                .foregroundStyle(PhiaTheme.primaryText)
                .frame(width: PhiaTheme.barIconSize, height: PhiaTheme.barIconSize)
        }
        .buttonStyle(.plain)
        .frame(width: PhiaTheme.barControlHeight, height: PhiaTheme.barControlHeight)
        .glassEffect(in: .circle)
    }
}

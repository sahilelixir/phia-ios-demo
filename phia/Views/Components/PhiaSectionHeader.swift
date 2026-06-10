import SwiftUI

struct PhiaSectionHeader: View {
    let title: String
    var showsChevron = false

    var body: some View {
        HStack(alignment: .center, spacing: 6) {
            Text(title)
                .font(.phiaSectionTitle)
                .foregroundStyle(PhiaTheme.primaryText)

            Spacer(minLength: 0)

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(PhiaTheme.tertiaryText)
            }
        }
    }
}

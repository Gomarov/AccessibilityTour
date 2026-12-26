import SwiftUI

struct Product: Identifiable {
    let id: Int
    let name: String
    let price: String

    static let all = [
        Product(id: 1, name: "Green tea", price: "€6"),
        Product(id: 2, name: "Clay teapot", price: "€42"),
        Product(id: 3, name: "Tea strainer with a long bamboo handle", price: "€9"),
    ]
}

struct CatalogView: View {
    @State private var favorites: Set<Int> = []

    var body: some View {
        List(Product.all) { product in
            HStack {
                VStack(alignment: .leading) {
                    Text(product.name)
                    Text(product.price)
                }
                Spacer()
                Button {
                    favorites.formSymmetricDifference([product.id])
                } label: {
                    Image(systemName: favorites.contains(product.id) ? "heart.fill" : "heart")
                        // Fixed: the whole 44 × 44 area reacts to a tap.
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                // Fixed: the button says what it does and for which product.
                .accessibilityLabel("Favorite, \(product.name)")
                .accessibilityAddTraits(favorites.contains(product.id) ? .isSelected : [])
                .accessibilityIdentifier("catalog.favorite.\(product.id)")
            }
        }
        .navigationTitle("Catalog")
    }
}

struct BuggyCatalogView: View {
    var body: some View {
        List(Product.all) { product in
            HStack {
                VStack(alignment: .leading) {
                    // Bug: a fixed font size and one line, so large text settings do nothing.
                    Text(product.name).font(.system(size: 17)).lineLimit(1)
                    Text(product.price).font(.system(size: 13))
                }
                Spacer()
                // Bug: a 16 × 16 button, and its label is empty.
                Button {} label: {
                    Image(systemName: "heart")
                        .resizable()
                        .frame(width: 16, height: 16)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("")
                .accessibilityIdentifier("catalog.favorite.\(product.id)")
            }
        }
        .navigationTitle("Catalog")
    }
}

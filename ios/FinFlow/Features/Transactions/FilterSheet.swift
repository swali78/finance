import SwiftUI

struct FilterSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    @Binding var filter: TransactionFilter
    var onApply: (TransactionFilter) -> Void

    @State private var hasFrom = false
    @State private var hasTo = false

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                HStack {
                    Text("FILTERS").microLabel()
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
                    }
                }
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.top, Theme.Spacing.l)

                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                        Toggle(isOn: $hasFrom) {
                            Text("FROM DATE").microLabel()
                        }
                        .tint(Color.white)
                        if hasFrom {
                            DatePicker(
                                "",
                                selection: Binding(
                                    get: { filter.from ?? Date() },
                                    set: { filter.from = $0 }
                                ),
                                displayedComponents: .date
                            )
                            .datePickerStyle(.graphical)
                            .tint(.white)
                        }

                        Toggle(isOn: $hasTo) {
                            Text("TO DATE").microLabel()
                        }
                        .tint(Color.white)
                        if hasTo {
                            DatePicker(
                                "",
                                selection: Binding(
                                    get: { filter.to ?? Date() },
                                    set: { filter.to = $0 }
                                ),
                                displayedComponents: .date
                            )
                            .datePickerStyle(.graphical)
                            .tint(.white)
                        }

                        HairlineDivider()

                        Text("TYPE").microLabel()
                        HStack {
                            typeChip("ALL", nil)
                            typeChip("INCOME", .income)
                            typeChip("EXPENSE", .expense)
                        }

                        HairlineDivider()

                        Text("CATEGORY").microLabel()
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 8)], alignment: .leading, spacing: 8) {
                            CategoryChip(label: "ALL", selected: filter.categoryId == nil) { filter.categoryId = nil }
                            ForEach(store.categories) { cat in
                                CategoryChip(label: cat.name.uppercased(), selected: filter.categoryId == cat.id) {
                                    filter.categoryId = cat.id
                                }
                            }
                        }
                    }
                    .padding(Theme.Spacing.l)
                }

                Spacer()

                PrimaryButton(title: "Apply Filters") {
                    if !hasFrom { filter.from = nil }
                    if !hasTo { filter.to = nil }
                    onApply(filter)
                    dismiss()
                }
                .padding(Theme.Spacing.l)
            }
        }
        .onAppear {
            hasFrom = filter.from != nil
            hasTo = filter.to != nil
        }
    }

    private func typeChip(_ label: String, _ type: TransactionType?) -> some View {
        CategoryChip(label: label, selected: filter.type == type) {
            filter.type = type
        }
    }
}

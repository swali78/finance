import SwiftUI

struct TransactionRow: View {
    let transaction: Transaction
    let category: Category?

    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            IconTile(systemName: category?.icon ?? "square.grid.2x2")
            VStack(alignment: .leading, spacing: 2) {
                Text(category?.name.uppercased() ?? "OTHER")
                    .microLabel()
                Text(displayNote)
                    .font(FFFont.ui(15, weight: .medium))
                    .foregroundStyle(Theme.Palette.textPrimary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(FFFont.mono(10))
                    .foregroundStyle(Theme.Palette.textMuted)
                    .tracking(1.1)
            }
            Spacer()
            Text(amountString)
                .font(FFFont.display(17, weight: .regular))
                .foregroundStyle(transaction.type == .income ? Theme.Palette.income : Theme.Palette.textPrimary)
                .monospacedDigit()
        }
        .padding(.vertical, Theme.Spacing.m)
        .padding(.horizontal, Theme.Spacing.l)
    }

    private var displayNote: String {
        transaction.note.isEmpty ? (category?.name ?? "Transaction") : transaction.note
    }

    private var subtitle: String {
        let f = DateFormatter()
        f.dateFormat = "dd MMM · HH:mm"
        return f.string(from: transaction.date).uppercased()
    }

    private var amountString: String {
        let signed = transaction.type == .income ? transaction.amount : -transaction.amount
        return Money.signedFormat(signed)
    }
}

struct CompactTransactionRow: View {
    let transaction: Transaction
    let category: Category?

    var body: some View {
        HStack(spacing: Theme.Spacing.s) {
            VStack(alignment: .leading, spacing: 2) {
                Text(category?.name.uppercased() ?? "OTHER").microLabel()
                Text(transaction.note.isEmpty ? (category?.name ?? "Transaction") : transaction.note)
                    .font(FFFont.ui(14))
                    .foregroundStyle(Theme.Palette.textPrimary)
                    .lineLimit(1)
                Text(dateStamp)
                    .font(FFFont.mono(9))
                    .tracking(1.0)
                    .foregroundStyle(Theme.Palette.textMuted)
            }
            Spacer()
            Text(amount)
                .font(FFFont.display(15))
                .foregroundStyle(Theme.Palette.textPrimary)
                .monospacedDigit()
        }
    }

    private var amount: String {
        let v = transaction.type == .income ? transaction.amount : -transaction.amount
        return Money.signedFormat(v)
    }
    private var dateStamp: String {
        let f = DateFormatter()
        f.dateFormat = "dd MMM"
        return f.string(from: transaction.date).uppercased()
    }
}

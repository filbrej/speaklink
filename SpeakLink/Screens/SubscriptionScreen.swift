//
//  SubscriptionScreen.swift
//  SpeakLink
//
//  Created by Filip Brej
//

import SwiftUI
import StoreKit

struct SubscriptionScreen: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AppStorageKeys.hapticsEnabled) private var hapticsEnabled = true
    @State private var selectedTier: SubscriptionTier = .yearly
    @State private var isPurchasing = false
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var loadFailed = false
    @State private var isRetrying = false
    // Product IDs whose introductory offer this user can still redeem
    @State private var introEligibleIDs: Set<String> = []

    // Add a callback for successful subscription
    var onSubscribe: (() -> Void)?

    private let maxContentWidth: CGFloat = 560

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                HeroHeader()

                VStack(spacing: 24) {
                    benefitsSection
                    ComparisonTable()
                    planSection
                }
                .frame(maxWidth: maxContentWidth)
                .padding(.horizontal, Theme.spacing)
                .padding(.top, 24)
                .padding(.bottom, Theme.spacing)
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            bottomBar
        }
        .overlay(alignment: .topLeading) {
            closeButton
        }
        .alert("Something went wrong", isPresented: $showError) {
            Button("OK") { showError = false }
        } message: {
            Text(errorMessage)
        }
        .sensoryFeedback(.selection, trigger: selectedTier) { _, _ in hapticsEnabled }
        .task(id: store.products.map(\.id)) {
            selectAvailableTierIfNeeded()
            await refreshIntroEligibility()
        }
        .task {
            await waitForProducts()
        }
    }

    // MARK: - Close

    private var closeButton: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "xmark")
                .font(.body.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 44, height: 44)
                .background(Color(.tertiarySystemFill), in: Circle())
        }
        .padding(.leading, Theme.spacing)
        .padding(.top, 8)
        .accessibilityLabel("Close")
        .accessibilityHint("Closes SpeakLink Pro without purchasing")
    }

    // MARK: - Benefits

    private var benefitsSection: some View {
        VStack(alignment: .leading, spacing: Theme.spacing) {
            SectionTitle("Everything in Pro")

            VStack(alignment: .leading, spacing: 18) {
                ForEach(PremiumFeature.allCases, id: \.self) { feature in
                    BenefitRow(feature: feature)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
        }
    }

    // MARK: - Plans

    @ViewBuilder
    private var planSection: some View {
        VStack(alignment: .leading, spacing: Theme.spacing) {
            SectionTitle("Choose your plan")

            if store.products.isEmpty {
                if loadFailed {
                    loadErrorView
                } else {
                    loadingView
                }
            } else {
                VStack(spacing: 12) {
                    ForEach(availableTiers, id: \.self) { tier in
                        if let product = store.getProductForTier(tier) {
                            PlanCard(
                                tier: tier,
                                product: product,
                                isSelected: selectedTier == tier,
                                savingsPercent: tier == .yearly ? yearlySavingsPercent : nil,
                                monthlyEquivalent: tier == .yearly ? yearlyMonthlyEquivalent : nil,
                                trialText: trialText(for: product)
                            ) {
                                withAnimation(.spring(duration: 0.3)) {
                                    selectedTier = tier
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var loadingView: some View {
        HStack(spacing: 12) {
            ProgressView()
            Text("Loading plans…")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 120)
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    private var loadErrorView: some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.exclamationmark")
                .font(.title)
                .foregroundStyle(.secondary)
            Text("Couldn't load plans")
                .font(.headline)
            Text("Check your internet connection and try again.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                Task { await retryLoadingProducts() }
            } label: {
                if isRetrying {
                    ProgressView()
                } else {
                    Label("Try Again", systemImage: "arrow.clockwise")
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(isRetrying)
        }
        .frame(maxWidth: .infinity)
        .cardStyle(padding: 24)
    }

    // MARK: - Sticky bottom bar

    private var bottomBar: some View {
        VStack(spacing: 10) {
            Button {
                Task { await purchaseSubscription() }
            } label: {
                HStack(spacing: 8) {
                    if isPurchasing {
                        ProgressView()
                            .tint(.white)
                    }
                    Text(isPurchasing ? "Processing…" : ctaTitle)
                }
            }
            .buttonStyle(PrimaryButtonStyle(gradient: Theme.premiumGradient))
            .disabled(isPurchasing || selectedProduct == nil)
            .opacity(selectedProduct == nil ? 0.6 : 1)
            .accessibilityHint(renewalText ?? "")

            if let renewalText {
                Text(renewalText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 6) {
                Button("Restore Purchases") {
                    Task { await restorePurchases() }
                }
                .disabled(isPurchasing)
                Text("·").foregroundStyle(.tertiary).accessibilityHidden(true)
                Link("Terms of Use", destination: URL(string: Constants.eula)!)
                Text("·").foregroundStyle(.tertiary).accessibilityHidden(true)
                Link("Privacy Policy", destination: URL(string: Constants.privacyPolicy)!)
            }
            .font(.footnote.weight(.medium))
            .tint(.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(minHeight: 44)
        }
        .frame(maxWidth: maxContentWidth)
        .padding(.horizontal, Theme.spacing)
        .padding(.top, 12)
        .frame(maxWidth: .infinity)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }

    // MARK: - Pricing helpers

    /// Lifetime last, yearly first so the recommended plan leads
    private var availableTiers: [SubscriptionTier] {
        [.yearly, .monthly, .lifetime].filter { store.getProductForTier($0) != nil }
    }

    private var selectedProduct: Product? {
        store.getProductForTier(selectedTier)
    }

    /// Whole-number savings of yearly vs paying monthly for 12 months
    private var yearlySavingsPercent: Int? {
        guard let yearly = store.getProductForTier(.yearly),
              let monthly = store.getProductForTier(.monthly),
              monthly.price > 0 else { return nil }
        let fullYear = monthly.price * 12
        let ratio = (fullYear - yearly.price) / fullYear
        let percent = Int(NSDecimalNumber(decimal: ratio * 100).doubleValue.rounded(.down))
        return percent > 0 ? percent : nil
    }

    private var yearlyMonthlyEquivalent: String? {
        guard let yearly = store.getProductForTier(.yearly) else { return nil }
        return (yearly.price / 12).formatted(yearly.priceFormatStyle)
    }

    private func introOffer(for product: Product) -> Product.SubscriptionOffer? {
        guard introEligibleIDs.contains(product.id) else { return nil }
        return product.subscription?.introductoryOffer
    }

    private func trialText(for product: Product) -> String? {
        guard let offer = introOffer(for: product) else { return nil }
        let period = offer.period.readableLength
        switch offer.paymentMode {
        case .freeTrial:
            return "\(period) free trial"
        default:
            return "Intro offer: \(offer.displayPrice) for \(period)"
        }
    }

    private var hasFreeTrial: Bool {
        guard let product = selectedProduct, let offer = introOffer(for: product) else { return false }
        return offer.paymentMode == .freeTrial
    }

    private var ctaTitle: String {
        if hasFreeTrial { return "Start free trial" }
        return selectedTier == .lifetime ? "Unlock Lifetime Access" : "Continue"
    }

    /// Plain-language billing terms for the selected plan (App Store 3.1.2)
    private var renewalText: String? {
        guard let product = selectedProduct else { return nil }
        guard let unit = selectedTier.billingUnit else {
            return "One-time payment of \(product.displayPrice). No subscription, no renewals."
        }
        let price = "\(product.displayPrice)/\(unit)"
        if let offer = introOffer(for: product) {
            let period = offer.period.readableLength.lowercased()
            if offer.paymentMode == .freeTrial {
                return "Free for \(period), then \(price). Renews automatically until canceled. Cancel anytime in Settings at least 24 hours before renewal."
            }
            return "\(offer.displayPrice) for \(period), then \(price). Renews automatically until canceled. Cancel anytime in Settings."
        }
        return "Renews at \(price) until canceled. Cancel anytime in Settings at least 24 hours before renewal."
    }

    // MARK: - Actions

    /// Falls back to the first plan on sale when the preferred one didn't load
    private func selectAvailableTierIfNeeded() {
        guard selectedProduct == nil, let firstTier = availableTiers.first else { return }
        selectedTier = firstTier
    }

    private func refreshIntroEligibility() async {
        var eligible: Set<String> = []
        for product in store.products {
            if let subscription = product.subscription,
               subscription.introductoryOffer != nil,
               await subscription.isEligibleForIntroOffer {
                eligible.insert(product.id)
            }
        }
        introEligibleIDs = eligible
    }

    /// Show the error state if the store still has no products after a short wait
    private func waitForProducts() async {
        guard store.products.isEmpty else { return }
        try? await Task.sleep(for: .seconds(8))
        if store.products.isEmpty { loadFailed = true }
    }

    private func retryLoadingProducts() async {
        isRetrying = true
        await store.fetchProducts()
        isRetrying = false
        loadFailed = store.products.isEmpty
    }

    private func purchaseSubscription() async {
        guard let product = selectedProduct else {
            errorMessage = "Product not available. Please try again later."
            showError = true
            return
        }

        isPurchasing = true

        do {
            try await store.purchase(product)
            isPurchasing = false
            // Cancelled or pending purchases leave the paywall open
            if store.isSubscribed() {
                onSubscribe?()
                dismiss()
            }
        } catch {
            isPurchasing = false
            errorMessage = "Purchase failed: \(error.localizedDescription)"
            showError = true
        }
    }

    private func restorePurchases() async {
        isPurchasing = true

        await store.restorePurchases()

        isPurchasing = false

        if store.isSubscribed() {
            onSubscribe?()
            dismiss()
        } else {
            errorMessage = "No purchases found to restore."
            showError = true
        }
    }
}

// MARK: - Hero

private struct HeroHeader: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Theme.premium)
                .frame(width: 68, height: 68)
                .background(Theme.premium.opacity(0.14), in: Circle())
                .accessibilityHidden(true)

            Text("SpeakLink Pro")
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .accessibilityAddTraits(.isHeader)

            Text("Type as much as you need, build your own phrase board and choose the voice that sounds like you. Everything free stays free.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 480)
        }
        .padding(.horizontal, 24)
        .padding(.top, 56)
        .padding(.bottom, 28)
        .frame(maxWidth: .infinity)
        .background(Theme.premium.opacity(0.08).ignoresSafeArea(edges: .top))
    }
}

private struct SectionTitle: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.system(.title3, design: .rounded, weight: .bold))
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Benefits

private struct BenefitRow: View {
    let feature: PremiumFeature

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: feature.iconName)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Theme.premiumGradient, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(feature.title)
                    .font(.headline)
                Text(feature.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Free vs Pro

private struct ComparisonTable: View {
    private enum Value {
        case text(String)
        case included
        case notIncluded
    }

    private struct Row: Identifiable {
        let id = UUID()
        let title: String
        let free: Value
        let pro: Value
    }

    private let rows: [Row] = [
        Row(title: "Typed phrases per day", free: .text("\(Constants.amountOfFreePhrases)"), pro: .text("Unlimited")),
        Row(title: "My Phrases", free: .text("\(Constants.amountOfFreeSavedPhrases)"), pro: .text("Unlimited")),
        Row(title: "Favorites", free: .notIncluded, pro: .included),
        Row(title: "Voices & pitch", free: .notIncluded, pro: .included),
        Row(title: "Pro drawing tools & sharing", free: .notIncluded, pro: .included),
        Row(title: "Quick Speak, Show mode & emergency help", free: .included, pro: .included)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacing) {
            SectionTitle("Free vs Pro")

            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 0) {
                GridRow {
                    Text("Feature")
                        .accessibilityHidden(true)
                    Text("Free")
                        .gridColumnAlignment(.center)
                    Text("Pro")
                        .foregroundStyle(.indigo)
                        .gridColumnAlignment(.center)
                }
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.secondary)
                .padding(.bottom, 10)
                .accessibilityHidden(true)

                ForEach(rows) { row in
                    Divider()
                        .gridCellUnsizedAxes(.horizontal)
                    GridRow {
                        Text(row.title)
                            .font(.subheadline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                        cell(row.free, isPro: false)
                            .frame(minWidth: 64)
                        cell(row.pro, isPro: true)
                            .frame(minWidth: 72)
                    }
                    .padding(.vertical, 10)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(row.title)
                    .accessibilityValue("Free: \(spoken(row.free)). Pro: \(spoken(row.pro)).")
                }
            }
            .cardStyle()
        }
    }

    @ViewBuilder
    private func cell(_ value: Value, isPro: Bool) -> some View {
        switch value {
        case .text(let text):
            Text(text)
                .font(.subheadline.weight(isPro ? .bold : .regular))
                .foregroundStyle(isPro ? AnyShapeStyle(Theme.premium) : AnyShapeStyle(.primary))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        case .included:
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(isPro ? AnyShapeStyle(Theme.premium) : AnyShapeStyle(Theme.accent))
        case .notIncluded:
            Image(systemName: "minus")
                .foregroundStyle(.tertiary)
        }
    }

    private func spoken(_ value: Value) -> String {
        switch value {
        case .text(let text): text
        case .included: "included"
        case .notIncluded: "not included"
        }
    }
}

// MARK: - Plan card

private struct PlanCard: View {
    let tier: SubscriptionTier
    let product: Product
    let isSelected: Bool
    let savingsPercent: Int?
    let monthlyEquivalent: String?
    let trialText: String?
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(isSelected ? AnyShapeStyle(Theme.premium) : AnyShapeStyle(.tertiary))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(tier.displayName)
                            .font(.headline)
                        if tier == .yearly {
                            Text("Best Value")
                                .font(.caption2.weight(.heavy))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Theme.premiumGradient, in: Capsule())
                        }
                    }

                    if let subtitle {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if let trialText {
                        Label(trialText, systemImage: "gift.fill")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.indigo)
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 2) {
                    Text(product.displayPrice)
                        .font(.headline)
                        .monospacedDigit()
                    Text(priceCaption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.trailing)
            }
            .foregroundStyle(.primary)
            .padding(Theme.spacing)
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .background(
                Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                    .strokeBorder(isSelected ? AnyShapeStyle(Theme.premiumGradient) : AnyShapeStyle(Color(.separator).opacity(0.5)),
                                  lineWidth: isSelected ? 2.5 : 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint("Selects the \(tier.displayName.lowercased()) plan")
    }

    private var subtitle: String? {
        switch tier {
        case .yearly:
            var parts: [String] = []
            if let monthlyEquivalent { parts.append("Just \(monthlyEquivalent)/month") }
            if let savingsPercent { parts.append("Save \(savingsPercent)%") }
            return parts.isEmpty ? "Billed yearly" : parts.joined(separator: " · ")
        case .monthly:
            return "Billed monthly, cancel anytime"
        case .lifetime:
            return "Pay once, yours forever"
        }
    }

    private var priceCaption: String {
        switch tier {
        case .monthly: "per month"
        case .yearly: "per year"
        case .lifetime: "one time"
        }
    }
}

// MARK: - Helpers

private extension SubscriptionTier {
    /// Unit used in "price/unit" copy, nil for one-time purchases
    var billingUnit: String? {
        switch self {
        case .monthly: "month"
        case .yearly: "year"
        case .lifetime: nil
        }
    }
}

private extension Product.SubscriptionPeriod {
    /// "1 week", "3 days", "1 month"
    var readableLength: String {
        let unitName: String
        switch unit {
        case .day: unitName = value == 1 ? "day" : "days"
        case .week: unitName = value == 1 ? "week" : "weeks"
        case .month: unitName = value == 1 ? "month" : "months"
        case .year: unitName = value == 1 ? "year" : "years"
        @unknown default: unitName = "days"
        }
        return "\(value) \(unitName)"
    }
}

#Preview {
    SubscriptionScreen()
        .environmentObject(Store())
}

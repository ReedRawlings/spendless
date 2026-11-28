//
//  PaywallView.swift
//  SpendLess
//
//  Custom StoreKit 2 Paywall - warm, supportive design
//

import SwiftUI
import StoreKit

/// Simple paywall view matching the app's warm design system
struct SpendLessPaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(SubscriptionService.self) private var subscriptionService

    /// Optional callback for onboarding context. When nil, uses standard dismiss().
    var onComplete: (() -> Void)?

    /// Shown full-screen to people whose subscription has ended (hard paywall).
    /// Changes the header and offers a way to turn off app blocking so nobody is stuck
    /// with shielded apps they can no longer manage.
    var isLapsed: Bool = false

    @State private var showTurnOffBlockingConfirm = false
    /// Persisted: survives a relaunch, so resubscribing later still turns blocking back on
    @AppStorage(ScreenTimeManager.blockingTurnedOffWhileLapsedKey) private var blockingTurnedOff = false

    @State private var products: [Product] = []
    @State private var selectedProduct: Product?
    @State private var isLoading = true
    @State private var isPurchasing = false
    @State private var errorMessage: String?
    /// Product ID → whether this Apple ID can still redeem the product's introductory offer
    @State private var introOfferEligibility: [String: Bool] = [:]

    // Animation states
    @State private var headerVisible = false
    @State private var benefitsVisible = false
    @State private var plansVisible = false
    @State private var buttonVisible = false

    // Computed properties for dynamic text
    private var isAnnualSelected: Bool {
        selectedProduct?.id == AppConstants.ProductIdentifiers.annual
    }

    private var ctaButtonText: String {
        guard let selectedProduct else { return "Subscribe Now" }
        return freeTrialLength(for: selectedProduct) != nil ? "Start Free Trial" : "Subscribe Now"
    }

    /// Price summary under the button, built only from App Store data (no hardcoded prices or trial lengths)
    private var trialReminderText: String {
        guard let product = selectedProduct else { return "" }
        let period = isAnnualSelected ? "year" : "month"
        if let trial = freeTrialLength(for: product) {
            return "Free for \(trial), then \(product.displayPrice)/\(period). Auto-renews until cancelled."
        }
        return "\(product.displayPrice)/\(period). Auto-renews until cancelled."
    }

    /// e.g. "4 days", or nil if the product has no free trial or this Apple ID already used it
    private func freeTrialLength(for product: Product) -> String? {
        guard introOfferEligibility[product.id] == true,
              let offer = product.subscription?.introductoryOffer,
              offer.paymentMode == .freeTrial else { return nil }
        return Self.describe(offer.period)
    }

    private static func describe(_ period: Product.SubscriptionPeriod) -> String {
        let unit: String
        switch period.unit {
        case .day: unit = "day"
        case .week: unit = "week"
        case .month: unit = "month"
        case .year: unit = "year"
        @unknown default: unit = "day"
        }
        return "\(period.value) \(unit)\(period.value == 1 ? "" : "s")"
    }

    /// Annual savings vs paying monthly for 12 months, from real prices. nil if no saving.
    private var annualSavingsPercent: Int? {
        guard let annual = products.first(where: { $0.id == AppConstants.ProductIdentifiers.annual }),
              let monthly = products.first(where: { $0.id == AppConstants.ProductIdentifiers.monthly }),
              monthly.price > 0 else { return nil }
        let yearlyAtMonthly = monthly.price * 12
        let saving = (yearlyAtMonthly - annual.price) / yearlyAtMonthly * 100
        let percent = Int(NSDecimalNumber(decimal: saving).doubleValue.rounded(.down))
        return percent >= 5 ? percent : nil
    }

    var body: some View {
        ZStack {
            // Warm background
            Color.spendLessBackground.ignoresSafeArea()
            
            if isLoading {
                ProgressView()
                    .scaleEffect(1.2)
            } else {
                ScrollView {
                    VStack(spacing: SpendLessSpacing.lg) {
                        // Header (no close button - paywall is mandatory)
                        VStack(spacing: SpendLessSpacing.sm) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 40))
                                .foregroundStyle(Color.spendLessGold)
                                .padding(.top, SpendLessSpacing.md)

                            Text(isLapsed ? "Welcome back" : "You're ready to take control")
                                .font(SpendLessFont.title2)
                                .foregroundStyle(Color.spendLessTextPrimary)
                                .multilineTextAlignment(.center)

                            Text(isLapsed
                                 ? "Your subscription has ended. Pick a plan to keep your goals, waiting list and progress going."
                                 : "Unlock all the tools to break the cycle and start saving for what matters.")
                                .font(SpendLessFont.callout)
                                .foregroundStyle(Color.spendLessTextSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, SpendLessSpacing.md)
                        }
                        .opacity(headerVisible ? 1 : 0)
                        .offset(y: headerVisible ? 0 : 20)
                        
                        // Benefits
                        VStack(spacing: SpendLessSpacing.sm) {
                            BenefitRow(icon: "shield.fill", text: "Block shopping apps when you need it")
                            BenefitRow(icon: "clock.fill", text: "7-day waiting list for impulse buys")
                            BenefitRow(icon: "target", text: "Track progress toward your goals")
                            BenefitRow(icon: "wind", text: "Breathing exercises for tough moments")
                        }
                        .padding(SpendLessSpacing.lg)
                        .background(Color.spendLessCardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: SpendLessRadius.lg))
                        .padding(.horizontal, SpendLessSpacing.lg)
                        .opacity(benefitsVisible ? 1 : 0)
                        .offset(y: benefitsVisible ? 0 : 20)
                        
                        // Products didn't load (offline, App Store hiccup): offer a retry instead of a dead end.
                        // Restore Purchases and the legal links below stay available.
                        if products.isEmpty {
                            VStack(spacing: SpendLessSpacing.md) {
                                Image(systemName: "wifi.exclamationmark")
                                    .font(.system(size: 28))
                                    .foregroundStyle(Color.spendLessTextMuted)
                                Text("We couldn't load the subscription options.")
                                    .font(SpendLessFont.headline)
                                    .foregroundStyle(Color.spendLessTextPrimary)
                                    .multilineTextAlignment(.center)
                                Text("Check your internet connection and try again. If you already subscribe, tap Restore Purchases.")
                                    .font(SpendLessFont.callout)
                                    .foregroundStyle(Color.spendLessTextSecondary)
                                    .multilineTextAlignment(.center)
                                PrimaryButton("Try Again", icon: "arrow.clockwise") {
                                    Task { await loadProducts() }
                                }
                            }
                            .padding(SpendLessSpacing.lg)
                            .background(Color.spendLessCardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: SpendLessRadius.lg))
                            .padding(.horizontal, SpendLessSpacing.lg)
                        }

                        // Subscription options
                        VStack(spacing: SpendLessSpacing.sm) {
                            ForEach(products.sorted { $0.price > $1.price }, id: \.id) { product in
                                let isAnnual = product.id == AppConstants.ProductIdentifiers.annual
                                SubscriptionOption(
                                    product: product,
                                    isSelected: selectedProduct?.id == product.id,
                                    isAnnual: isAnnual,
                                    trialText: freeTrialLength(for: product).map { "\($0) free trial" },
                                    savingsPercent: isAnnual ? annualSavingsPercent : nil
                                ) {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        selectedProduct = product
                                        HapticFeedback.lightSuccess()
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, SpendLessSpacing.lg)
                        .opacity(plansVisible ? 1 : 0)
                        .offset(y: plansVisible ? 0 : 20)
                        
                        // Error message
                        if let error = errorMessage {
                            Text(error)
                                .font(SpendLessFont.caption)
                                .foregroundStyle(Color.spendLessError)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, SpendLessSpacing.lg)
                        }
                        
                        // CTA Button (hidden until there's something to buy)
                        if !products.isEmpty {
                        VStack(spacing: SpendLessSpacing.md) {
                            PrimaryButton(
                                isPurchasing ? "Processing..." : ctaButtonText,
                                icon: isPurchasing ? nil : "arrow.right",
                                isLoading: isPurchasing,
                                isDisabled: selectedProduct == nil
                            ) {
                                Task {
                                    await handlePurchase()
                                }
                            }
                            .padding(.horizontal, SpendLessSpacing.lg)

                            // Trial reminder (only for annual)
                            Text(trialReminderText)
                                .font(SpendLessFont.caption)
                                .foregroundStyle(Color.spendLessTextMuted)
                        }
                        .opacity(buttonVisible ? 1 : 0)
                        .offset(y: buttonVisible ? 0 : 20)
                        }

                        // Footer
                        VStack(spacing: SpendLessSpacing.sm) {
                            Button {
                                Task {
                                    await handleRestore()
                                }
                            } label: {
                                Text("Restore Purchases")
                                    .font(SpendLessFont.callout)
                                    .foregroundStyle(Color.spendLessTextSecondary)
                            }
                            
                            // Subscription disclosure (App Review guideline 3.1.2)
                            Text("Payment is charged to your Apple Account when you confirm, or when a free trial ends. Your subscription renews automatically at the same price unless you cancel at least 24 hours before the end of the current period. Manage or cancel anytime in Settings › Apple Account › Subscriptions.")
                                .font(SpendLessFont.caption)
                                .foregroundStyle(Color.spendLessTextMuted)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, SpendLessSpacing.lg)

                            HStack(spacing: SpendLessSpacing.md) {
                                Link("Terms of Use", destination: AppConstants.LegalURLs.termsOfUse)
                                Text("·")
                                Link("Privacy Policy", destination: AppConstants.LegalURLs.privacyPolicy)
                            }
                            .font(SpendLessFont.caption)
                            .foregroundStyle(Color.spendLessTextSecondary)

                            if isLapsed {
                                if blockingTurnedOff {
                                    Text("App blocking is off. Subscribe anytime to turn it back on.")
                                        .font(SpendLessFont.caption)
                                        .foregroundStyle(Color.spendLessTextMuted)
                                        .multilineTextAlignment(.center)
                                        .padding(.horizontal, SpendLessSpacing.lg)
                                } else {
                                    Button("Turn off app blocking") {
                                        showTurnOffBlockingConfirm = true
                                    }
                                    .font(SpendLessFont.caption)
                                    .foregroundStyle(Color.spendLessTextMuted)
                                    .padding(.top, SpendLessSpacing.xs)
                                }
                            }
                        }
                        .padding(.bottom, SpendLessSpacing.xxl)
                    }
                }
            }
        }
        .task {
            await loadProducts()
            animateIn()
        }
        .confirmationDialog(
            "Turn off app blocking?",
            isPresented: $showTurnOffBlockingConfirm,
            titleVisibility: .visible
        ) {
            Button("Turn Off Blocking", role: .destructive) {
                ScreenTimeManager.shared.turnOffBlockingWhileLapsed()
            }
        } message: {
            Text("Your shopping apps will open normally. Your goals and history stay saved.")
        }
    }
    
    // MARK: - Actions
    
    private func loadProducts() async {
        isLoading = true
        errorMessage = nil
        do {
            products = try await subscriptionService.getAvailableProducts()
            for product in products {
                introOfferEligibility[product.id] = await product.subscription?.isEligibleForIntroOffer ?? false
            }
            // Default to annual (better value)
            selectedProduct = products.first { $0.id == AppConstants.ProductIdentifiers.annual }
                ?? products.first
            isLoading = false
        } catch {
            // The retry card explains this; no separate error line needed
            products = []
            selectedProduct = nil
            isLoading = false
        }
    }
    
    private func animateIn() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation(.easeOut(duration: 0.4)) {
                headerVisible = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            withAnimation(.easeOut(duration: 0.4)) {
                benefitsVisible = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            withAnimation(.easeOut(duration: 0.4)) {
                plansVisible = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            withAnimation(.easeOut(duration: 0.4)) {
                buttonVisible = true
            }
        }
    }
    
    private func handlePurchase() async {
        guard let product = selectedProduct else { return }

        isPurchasing = true
        errorMessage = nil

        do {
            _ = try await subscriptionService.purchase(product)
            HapticFeedback.celebration()
            handleCompletion()
        } catch SubscriptionError.purchaseCancelled {
            // User cancelled - no error message needed
        } catch {
            errorMessage = "Something went wrong. Please try again."
        }

        isPurchasing = false
    }

    private func handleRestore() async {
        isPurchasing = true
        errorMessage = nil

        do {
            try await subscriptionService.restorePurchases()
            if subscriptionService.hasProAccess {
                HapticFeedback.celebration()
                handleCompletion()
            } else {
                errorMessage = "No active subscription found"
            }
        } catch {
            errorMessage = "Unable to restore purchases"
        }

        isPurchasing = false
    }

    /// Handle completion - uses onComplete callback for onboarding, dismiss() for settings
    private func handleCompletion() {
        // If they turned blocking off while lapsed, resubscribing turns it back on.
        // RootView also does this whenever the subscription becomes active.
        ScreenTimeManager.shared.restoreBlockingAfterResubscribeIfNeeded()
        if let onComplete {
            onComplete()
        } else {
            dismiss()
        }
    }
}

// MARK: - Benefit Row

private struct BenefitRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: SpendLessSpacing.md) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(Color.spendLessSecondary)
                .frame(width: 24)
            
            Text(text)
                .font(SpendLessFont.body)
                .foregroundStyle(Color.spendLessTextPrimary)
            
            Spacer()
        }
    }
}

// MARK: - Subscription Option

private struct SubscriptionOption: View {
    let product: Product
    let isSelected: Bool
    let isAnnual: Bool
    let trialText: String?
    let savingsPercent: Int?
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: SpendLessSpacing.md) {
                // Selection circle
                Circle()
                    .strokeBorder(isSelected ? Color.spendLessPrimary : Color.spendLessTextMuted, lineWidth: 2)
                    .background(
                        Circle()
                            .fill(isSelected ? Color.spendLessPrimary : Color.clear)
                            .padding(5)
                    )
                    .frame(width: 24, height: 24)
                
                // Plan details
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: SpendLessSpacing.xs) {
                        Text(isAnnual ? "Annual" : "Monthly")
                            .font(SpendLessFont.headline)
                            .foregroundStyle(Color.spendLessTextPrimary)

                        if let savingsPercent {
                            Text("Save \(savingsPercent)%")
                                .font(SpendLessFont.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.spendLessSecondary)
                                .padding(.horizontal, SpendLessSpacing.xs)
                                .padding(.vertical, 2)
                                .background(Color.spendLessSecondary.opacity(0.15))
                                .clipShape(Capsule())
                        }
                    }

                    if let trialText {
                        Text(trialText)
                            .font(SpendLessFont.caption)
                            .foregroundStyle(Color.spendLessTextMuted)
                    }
                }
                
                Spacer()
                
                // Price
                VStack(alignment: .trailing, spacing: 2) {
                    Text(product.displayPrice)
                        .font(SpendLessFont.headline)
                        .foregroundStyle(Color.spendLessTextPrimary)
                    
                    Text(isAnnual ? "/year" : "/month")
                        .font(SpendLessFont.caption)
                        .foregroundStyle(Color.spendLessTextMuted)
                }
            }
            .padding(SpendLessSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: SpendLessRadius.md)
                    .fill(Color.spendLessCardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: SpendLessRadius.md)
                            .strokeBorder(
                                isSelected ? Color.spendLessPrimary : Color.clear,
                                lineWidth: 2
                            )
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - View Modifier

struct PaywallModifier: ViewModifier {
    @Binding var isPresented: Bool
    
    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $isPresented) {
                SpendLessPaywallView()
            }
    }
}

extension View {
    func presentPaywall(isPresented: Binding<Bool>) -> some View {
        modifier(PaywallModifier(isPresented: isPresented))
    }
}

#Preview {
    SpendLessPaywallView()
        .environment(SubscriptionService.shared)
}

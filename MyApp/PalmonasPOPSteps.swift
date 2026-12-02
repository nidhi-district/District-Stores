import SwiftUI

private typealias M = BackstageTokens.Mapped
private typealias R = BackstageTokens.Responsive
private typealias C = POPColor

// MARK: - Form field

/// Label over a 52pt field. Locked fields read as filled in for you.
private struct POPField<Trailing: View>: View {
    let label: String
    @Binding var text: String
    var placeholder = ""
    var keyboard: UIKeyboardType = .default
    var content: UITextContentType? = nil
    var locked = false
    var error = false
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.custom("BeVietnamPro-Medium", size: 13, relativeTo: .footnote)).foregroundStyle(M.textSecondary)
            HStack(spacing: R.spacingSpace8) {
                TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(M.textTertiary))
                    .font(.custom("BeVietnamPro-Regular", size: 16, relativeTo: .body))
                    .foregroundStyle(locked ? M.textSecondary : M.textPrimary)
                    .keyboardType(keyboard)
                    .textContentType(content)
                    .disabled(locked)
                    .accessibilityLabel(label)
                trailing()
            }
            .padding(.horizontal, R.spacingSpace16)
            .frame(height: 52)
            .background(locked ? M.backgroundSecondary : M.surfacePrimary, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .strokeBorder(error ? M.hubTextClosed : M.borderModerate, lineWidth: R.stroke1Px))
        }
    }
}

private extension POPField where Trailing == EmptyView {
    init(label: String, text: Binding<String>, placeholder: String = "", keyboard: UIKeyboardType = .default,
         content: UITextContentType? = nil, locked: Bool = false) {
        self.init(label: label, text: text, placeholder: placeholder, keyboard: keyboard, content: content,
                  locked: locked, trailing: { EmptyView() })
    }
}

/// Small green "Verified" tag.
private struct POPVerifiedTag: View {
    var text = "Verified"

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "checkmark.seal.fill").font(.system(size: 11))
            Text(text).backstageText(.label3)
        }
        .foregroundStyle(C.success)
        .padding(.horizontal, R.spacingSpace8)
        .frame(height: 24)
        .background(C.successSurface, in: Capsule())
    }
}

// MARK: - 3 · Address

struct POPAddressView: View {
    @Environment(POPFlow.self) private var flow
    @FocusState private var focus: Field?

    private enum Field { case pin, line, name }

    var body: some View {
        @Bindable var flow = flow
        ScrollView {
            VStack(alignment: .leading, spacing: R.spacingSpace16) {
                POPPageTitle(title: "Your address", subtitle: "Shared only with Palmonas, for your plan record.")
                    .padding(.bottom, R.spacingSpace8)

                VStack(alignment: .leading, spacing: 6) {
                    POPField(label: "Pincode", text: Binding(get: { flow.pincode },
                                                            set: { flow.pincode = String($0.filter(\.isNumber).prefix(6)) }),
                             placeholder: "6-digit pincode", keyboard: .numberPad, content: .postalCode,
                             error: flow.pinState == .invalid) {
                        pinStatus
                    }
                    .focused($focus, equals: .pin)
                    pinMessage
                }

                POPField(label: "House no., building, street", text: $flow.addressLine,
                         placeholder: "e.g. Tower B, 1402, Vatika City", content: .streetAddressLine1)
                    .focused($focus, equals: .line)
                    .submitLabel(.next)
                    .onSubmit { focus = .name }

                POPField(label: "Area, city", text: .constant(flow.area), placeholder: "Filled in from your pincode", locked: true)

                POPField(label: "Name", text: $flow.name, placeholder: "Full name", content: .name)
                    .focused($focus, equals: .name)
                    .submitLabel(.done)

                POPField(label: "Phone number", text: .constant(flow.phone), locked: true) {
                    POPVerifiedTag()
                }
                Text("Your District number. Palmonas sends receipts here on WhatsApp.")
                    .backstageText(.label3)
                    .foregroundStyle(M.textTertiary)
                    .padding(.top, -10)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, R.spacingSpace12)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(M.backgroundPrimary.ignoresSafeArea())
        .safeAreaInset(edge: .top, spacing: 0) {
            POPTopBar(step: 2) { flow.path.removeLast() }
                .background(M.backgroundPrimary)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            POPDock {
                Button { focus = nil; flow.advance(from: .address, to: .nominee) } label: {
                    Text("Confirm address").frame(maxWidth: .infinity)
                }
                .buttonStyle(POPGoldButtonStyle())
                .disabled(!flow.addressReady)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: flow.pincode) { flow.checkPincode() }
        .onAppear { if flow.pincode.isEmpty { focus = .pin } }
        .sensoryFeedback(.success, trigger: flow.area)
    }

    @ViewBuilder private var pinStatus: some View {
        switch flow.pinState {
        case .checking: ProgressView().controlSize(.small)
        case .verified:
            Image(systemName: "checkmark")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Color(rgba: 0x2E9F5BFF), in: Circle())
                .transition(.scale.combined(with: .opacity))
                .accessibilityLabel("Pincode verified")
        case .invalid:
            Image(systemName: "exclamationmark.circle.fill").foregroundStyle(M.hubTextClosed)
        case .idle: EmptyView()
        }
    }

    @ViewBuilder private var pinMessage: some View {
        switch flow.pinState {
        case .verified(let area):
            Text("Verified · \(area)").backstageText(.label2).foregroundStyle(C.success)
        case .invalid:
            Text("We couldn't find this pincode. Check and try again.").backstageText(.label2).foregroundStyle(M.hubTextClosed)
        case .checking:
            Text("Checking pincode…").backstageText(.label2).foregroundStyle(M.textSecondary)
        case .idle:
            EmptyView()
        }
    }
}

// MARK: - 4 · Nominee

struct POPNomineeView: View {
    @Environment(POPFlow.self) private var flow
    @FocusState private var focus: Field?

    private enum Field { case name, dob }

    var body: some View {
        @Bindable var flow = flow
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                POPPageTitle(title: "Add a nominee", subtitle: "They can claim your plan value if something happens to you.")
                    .padding(.bottom, R.spacingSpace4)

                POPField(label: "Nominee's full name", text: $flow.nomineeName, placeholder: "As on their ID", content: .name)
                    .focused($focus, equals: .name)
                    .submitLabel(.next)
                    .onSubmit { focus = nil }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Relationship").font(.custom("BeVietnamPro-Medium", size: 13, relativeTo: .footnote)).foregroundStyle(M.textSecondary)
                    EditFlowLayout(spacing: R.spacingSpace8, rowSpacing: R.spacingSpace8) {
                        ForEach(POPFlow.Relationship.allCases) { r in
                            let on = flow.relationship == r
                            Button { flow.relationship = r } label: {
                                Text(r.rawValue)
                                    .backstageText(on ? .label1 : .body2)
                                    .foregroundStyle(M.textPrimary)
                                    .padding(.horizontal, 18)
                                    .frame(height: 44)
                                    .background(on ? C.bonusSurface : M.surfacePrimary, in: Capsule())
                                    .overlay(Capsule().strokeBorder(on ? C.bonus : M.borderModerate, lineWidth: on ? 2 : 1))
                            }
                            .buttonStyle(PressableStyle())
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                    .sensoryFeedback(.selection, trigger: flow.relationship)
                }

                VStack(alignment: .leading, spacing: 6) {
                    POPField(label: "Nominee's date of birth",
                             text: Binding(get: { Self.format(flow.nomineeDOB) },
                                           set: { flow.nomineeDOB = String($0.filter(\.isNumber).prefix(8)) }),
                             placeholder: "DD / MM / YYYY", keyboard: .numberPad) {
                        if flow.dobValid {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(C.success)
                        }
                    }
                    .focused($focus, equals: .dob)
                    if flow.nomineeDOB.count == 8 && !flow.dobValid {
                        Text("Enter a real date, like 14 / 03 / 1968").backstageText(.label2).foregroundStyle(M.hubTextClosed)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, R.spacingSpace12)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(M.backgroundPrimary.ignoresSafeArea())
        .safeAreaInset(edge: .top, spacing: 0) {
            POPTopBar(step: 3) { flow.path.removeLast() }
                .background(M.backgroundPrimary)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            POPDock {
                Button { focus = nil; flow.advance(from: .nominee, to: .summary) } label: {
                    Text("Save nominee").frame(maxWidth: .infinity)
                }
                .buttonStyle(POPGoldButtonStyle())
                .disabled(!flow.nomineeReady)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    /// DDMMYYYY → "DD / MM / YYYY" as it's typed.
    static func format(_ digits: String) -> String {
        var out = ""
        for (i, ch) in digits.enumerated() {
            if i == 2 || i == 4 { out += " / " }
            out.append(ch)
        }
        return out
    }
}

// MARK: - 5 · Summary

struct POPSummaryView: View {
    @Environment(POPFlow.self) private var flow
    /// Debug builds accept `-popPay` to open checkout on arrival.
    @State private var paying = false
    @State private var terms = false

    var body: some View {
        @Bindable var flow = flow
        ScrollView {
            VStack(spacing: R.spacingSpace24) {
                hero
                plan
                keyDates
                details
                consent
            }
            .padding(.horizontal, R.spacingSpace16)
            .padding(.top, R.spacingSpace8)
            .padding(.bottom, R.spacingSpace24)
        }
        .scrollIndicators(.hidden)
        #if DEBUG
        // `-popSummaryBottom` opens the review scrolled to the consent.
        .defaultScrollAnchor(ProcessInfo.processInfo.arguments.contains("-popSummaryBottom") ? .bottom : .top)
        #endif
        .background(M.backgroundPrimary.ignoresSafeArea())
        .safeAreaInset(edge: .top, spacing: 0) {
            POPTopBar(step: 4) { flow.path.removeLast() }
                .background(M.backgroundPrimary)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            POPDock {
                Button { paying = true } label: {
                    HStack(spacing: R.spacingSpace8) {
                        Image(systemName: "lock.fill").font(.system(size: 13, weight: .semibold))
                        Text("Pay \(rupees(flow.amount))")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(POPGoldButtonStyle())
                .disabled(!flow.agreed)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $paying) { POPPaySheet() }
        #if DEBUG
        .task {
            guard ProcessInfo.processInfo.arguments.contains("-popPay") else { return }
            flow.agreed = true
            try? await Task.sleep(for: .seconds(1))
            paying = true
        }
        #endif
        .sheet(isPresented: $terms) { POPTermsSheet() }
    }

    /// The page title, with the plan in one line under it.
    private var hero: some View {
        POPPageTitle(title: "Review your plan",
                     subtitle: "\(rupees(flow.amount)) a month, on the \(POPDate.ordinal(flow.sipDay)), for 5 months")
    }

    /// The sum, top to bottom: what you pay, what Palmonas adds, what you shop with.
    private var plan: some View {
        card("Your plan") {
            line("You pay", "5 × \(rupees(flow.amount))", rupees(flow.payable))
            line("Palmonas adds", "6th month, free", "+ \(rupees(flow.bonus))", value: C.gold)
            rule
            HStack {
                Text("You shop for").font(POPFont.emphasis).foregroundStyle(M.textPrimary)
                Spacer()
                Text(rupees(flow.worth)).font(.custom("BeVietnamPro-SemiBold", size: 18, relativeTo: .headline)).foregroundStyle(M.textPrimary)
            }
            .padding(.vertical, 14)
            .accessibilityElement(children: .combine)
        }
    }

    private var keyDates: some View {
        let dates = flow.instalments
        return card("Key dates") {
            line("First payment", nil, "Today")
            line("Last payment", nil, POPDate.full(dates[dates.count - 1]))
            line("Shop between", nil, "\(POPDate.short(flow.maturity)) – \(POPDate.full(flow.redeemEnd))")
            HStack(spacing: 6) {
                Image(systemName: "bell").font(.system(size: 10, weight: .semibold))
                Text("We'll remind you before each payment")
            }
            .font(POPFont.caption)
            .foregroundStyle(M.textSecondary)
            .padding(.bottom, 14)
        }
    }

    private var details: some View {
        card("Your details") {
            detailRow("Nominee", "\(flow.nomineeName) · \(flow.relationship?.rawValue ?? "")") { flow.path.append(.nominee) }
            rule
            detailRow("Address", "\(flow.addressLine), \(flow.area) \(flow.pincode)") { flow.path.append(.address) }
        }
    }

    // Building blocks

    private func card<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            POPSectionLabel(title)
                .padding(.top, 16)
                .padding(.bottom, 4)
            content()
        }
        .padding(.horizontal, R.spacingSpace16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(M.surfacePrimary, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16))
        .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner16).strokeBorder(M.borderSubtle, lineWidth: R.stroke1Px))
    }

    private func line(_ label: String, _ note: String?, _ value: String, value tint: Color = M.textPrimary) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(M.textSecondary)
            if let note { Text(note).font(POPFont.caption).foregroundStyle(M.textTertiary) }
            Spacer(minLength: R.spacingSpace8)
            Text(value).fontWeight(.semibold).foregroundStyle(tint)
        }
        .font(POPFont.row)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }

    private var rule: some View {
        Rectangle().fill(M.borderSubtle).frame(height: R.stroke1Px)
    }

    private func detailRow(_ title: String, _ value: String, edit: @escaping () -> Void) -> some View {
        HStack(spacing: R.spacingSpace12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(POPFont.caption).foregroundStyle(M.textTertiary)
                Text(value).font(.custom("BeVietnamPro-Medium", size: 14, relativeTo: .subheadline))
                    .foregroundStyle(M.textPrimary).lineLimit(2)
            }
            Spacer(minLength: 0)
            Button("Edit", action: edit)
                .font(.custom("BeVietnamPro-SemiBold", size: 13, relativeTo: .footnote))
                .foregroundStyle(C.gold)
                .frame(minWidth: 44, minHeight: 44)
                .accessibilityLabel("Edit \(title.lowercased())")
        }
        .padding(.vertical, 6)
    }

    /// One checkbox, carrying the one rule people must accept: savings buy jewellery, not cash.
    private var consent: some View {
        @Bindable var flow = flow
        return HStack(alignment: .top, spacing: R.spacingSpace12) {
            Button { flow.agreed.toggle() } label: {
                HStack(alignment: .top, spacing: R.spacingSpace12) {
                    Image(systemName: flow.agreed ? "checkmark.square.fill" : "square")
                        .font(.system(size: 20))
                        .foregroundStyle(flow.agreed ? C.gold : M.iconTertiary)
                    Text("I'm 18+, and I understand my savings can only buy Palmonas jewellery and can't be refunded.")
                        .font(.custom("BeVietnamPro-Regular", size: 13, relativeTo: .footnote))
                        .foregroundStyle(M.textSecondary)
                        .lineSpacing(3)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(flow.agreed ? .isSelected : [])
            .sensoryFeedback(.selection, trigger: flow.agreed)
            Spacer(minLength: 0)
        }
        .safeAreaInset(edge: .bottom, spacing: 2) {
            Button("Read the full T&Cs") { terms = true }
                .font(.custom("BeVietnamPro-Medium", size: 13, relativeTo: .footnote))
                .foregroundStyle(C.gold)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 32)
                .frame(minHeight: 32)
        }
    }
}

// MARK: - District checkout

/// District's payment sheet for the first instalment, with UPI AutoPay for the rest.
struct POPPaySheet: View {
    @Environment(POPFlow.self) private var flow
    @Environment(\.dismiss) private var dismiss
    @State private var method = "gpay"
    @State private var paying = false

    private static let methods: [(id: String, name: String, mark: String, tint: UInt32)] = [
        ("gpay", "Google Pay", "G", 0x1A73E8FF),
        ("phonepe", "PhonePe", "Pe", 0x5F259FFF),
        ("paytm", "Paytm UPI", "P", 0x00BAF2FF),
        ("upi", "Pay with any UPI ID", "@", 0x3A3A44FF),
    ]

    var body: some View {
        @Bindable var flow = flow
        VStack(alignment: .leading, spacing: R.spacingSpace16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Pay \(rupees(flow.amount))").backstageText(.title1).foregroundStyle(M.textPrimary)
                    Text("Instalment 1 of 5 · Palmonas POP").backstageText(.body3).foregroundStyle(M.textSecondary)
                }
                Spacer()
                SheetCircleButton(systemName: "xmark", label: "Close") { dismiss() }
                    .disabled(paying)
            }

            VStack(spacing: 0) {
                ForEach(Array(Self.methods.enumerated()), id: \.element.id) { i, m in
                    if i > 0 { Rectangle().fill(M.borderSubtle).frame(height: R.stroke1Px).padding(.leading, 56) }
                    Button { method = m.id } label: {
                        HStack(spacing: R.spacingSpace12) {
                            Group {
                                if m.id == "gpay" {
                                    Text("G").font(.custom("BeVietnamPro-Bold", size: 16)).foregroundStyle(Color(rgba: 0x1A73E8FF))
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                        .background(.white, in: Circle())
                                } else {
                                    Text(m.mark).font(.custom("BeVietnamPro-Bold", size: 14)).foregroundStyle(.white)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                        .background(Color(rgba: m.tint), in: Circle())
                                }
                            }
                            .frame(width: 36, height: 36)
                            Text(m.name).backstageText(.body2).foregroundStyle(M.textPrimary)
                            Spacer()
                            Image(systemName: method == m.id ? "largecircle.fill.circle" : "circle")
                                .font(.system(size: 20))
                                .foregroundStyle(method == m.id ? C.bonus : M.iconTertiary)
                        }
                        .padding(.horizontal, R.spacingSpace12)
                        .frame(height: 60)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(method == m.id ? .isSelected : [])
                }
            }
            .background(M.surfacePrimary, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16))
            .sensoryFeedback(.selection, trigger: method)

            Toggle(isOn: $flow.autopay) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("AutoPay the next 4 instalments").backstageText(.label1).foregroundStyle(M.textPrimary)
                    Text("A UPI AutoPay mandate of up to \(rupees(flow.amount)) a month. We'll remind you a day before each one.")
                        .backstageText(.body3)
                        .foregroundStyle(M.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(C.bonus)
            .padding(14)
            .background(M.surfacePrimary, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16))

            Spacer(minLength: 0)

            POPSecureLine(text: "100% secure payment · UPI powered by NPCI")
            Button(action: pay) {
                Group {
                    if paying {
                        HStack(spacing: R.spacingSpace8) {
                            ProgressView().tint(M.textInverse)
                            Text("Waiting for \(Self.methods.first { $0.id == method }?.name ?? "UPI")…")
                        }
                    } else {
                        Text("Pay \(rupees(flow.amount))")
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(POPGoldButtonStyle())
            .allowsHitTesting(!paying)
        }
        .padding(20)
        .presentationDetents([.height(620)])
        .presentationDragIndicator(paying ? .hidden : .visible)
        .presentationBackground(M.backgroundSecondary)
        .interactiveDismissDisabled(paying)
    }

    private func pay() {
        paying = true
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.6))
            dismiss()
            try? await Task.sleep(for: .milliseconds(350))
            flow.isLive = true
        }
    }
}

// MARK: - 6 · Plan live

struct POPLiveView: View {
    @Environment(POPFlow.self) private var flow
    @State private var appeared = false
    @State private var copied = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView {
            VStack(spacing: R.spacingSpace24) {
                badge
                    .padding(.top, 56)
                VStack(spacing: R.spacingSpace8) {
                    Text("Your plan is live")
                        .font(POPFont.pageTitle)
                        .foregroundStyle(.white)
                        .accessibilityAddTraits(.isHeader)
                    Text("\(rupees(flow.amount)) paid · Payment 1 of 5")
                        .font(POPFont.row)
                        .foregroundStyle(M.textSecondary)
                }
                .multilineTextAlignment(.center)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 12)

                progress
                planCard
                nextSteps
            }
            .padding(.horizontal, 20)
            .padding(.bottom, R.spacingSpace24)
        }
        .scrollIndicators(.hidden)
        .background {
            ZStack(alignment: .top) {
                M.backgroundPrimary
                LinearGradient(colors: [C.plum, C.plumDeep, M.backgroundPrimary], startPoint: .top, endPoint: .bottom)
                    .frame(height: 520)
                RadialGradient(colors: [C.gold.opacity(0.22), .clear], center: UnitPoint(x: 0.5, y: 0.18), startRadius: 0, endRadius: 260)
            }
            .ignoresSafeArea()
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            POPDock {
                HStack(spacing: R.spacingSpace12) {
                    Button { flow.close() } label: { Text("Shop Palmonas").frame(maxWidth: .infinity) }
                        .buttonStyle(BackstageSecondaryButtonStyle())
                    Button { flow.close() } label: { Text("Done").frame(maxWidth: .infinity) }
                        .buttonStyle(POPGoldButtonStyle())
                }
            }
        }
        .sensoryFeedback(.success, trigger: appeared)
        .onAppear {
            withAnimation(reduceMotion ? .none : .spring(response: 0.6, dampingFraction: 0.65).delay(0.15)) { appeared = true }
        }
    }

    private var badge: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .strokeBorder(C.gold.opacity(0.35 - Double(i) * 0.1), lineWidth: 1)
                    .frame(width: 112 + CGFloat(i) * 36, height: 112 + CGFloat(i) * 36)
                    .scaleEffect(appeared ? 1 : 0.6)
                    .opacity(appeared ? 1 : 0)
                    .animation(reduceMotion ? nil : .spring(response: 0.8, dampingFraction: 0.7).delay(0.25 + Double(i) * 0.08), value: appeared)
            }
            Circle()
                .fill(LinearGradient(colors: [C.gold, C.goldDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 96, height: 96)
                .shadow(color: C.gold.opacity(0.5), radius: 24)
            Image(systemName: "checkmark")
                .font(.system(size: 40, weight: .bold))
                .foregroundStyle(C.plumDeep)
            ForEach(0..<6, id: \.self) { i in
                Image(systemName: "sparkle")
                    .font(.system(size: i.isMultiple(of: 2) ? 14 : 9, weight: .bold))
                    .foregroundStyle(C.gold)
                    .offset(x: cos(Double(i) * .pi / 3 + 0.4) * (appeared ? 96 : 40),
                            y: sin(Double(i) * .pi / 3 + 0.4) * (appeared ? 96 : 40))
                    .opacity(appeared ? 0.9 : 0)
            }
        }
        .frame(height: 190)
        .scaleEffect(appeared ? 1 : 0.5)
        .accessibilityHidden(true)
    }

    private var progress: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace12) {
            HStack {
                POPSectionLabel("Plan progress")
                Spacer()
                Text("1 of 5 paid").font(POPFont.caption).foregroundStyle(C.gold)
            }
            HStack(spacing: R.spacingSpace4) {
                ForEach(0..<6, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(i == 0 ? AnyShapeStyle(C.bonus) : i == 5 ? AnyShapeStyle(C.gold.opacity(0.25)) : AnyShapeStyle(M.surfaceSecondary))
                        .overlay {
                            if i == 5 { RoundedRectangle(cornerRadius: 3).strokeBorder(C.gold.opacity(0.7), style: StrokeStyle(lineWidth: 1, dash: [3, 2])) }
                        }
                        .frame(height: 8)
                }
            }
            HStack(spacing: R.spacingSpace8) {
                Image(systemName: flow.autopay ? "arrow.triangle.2.circlepath" : "bell.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(C.bonus)
                (Text("Next: ").foregroundStyle(M.textSecondary)
                 + Text("\(rupees(flow.amount)) on \(POPDate.full(flow.nextInstalment))").foregroundStyle(M.textPrimary).bold()
                 + Text(flow.autopay ? " · AutoPay on" : " · We'll remind you").foregroundStyle(M.textSecondary))
                    .font(POPFont.row)
            }
        }
        .padding(R.spacingSpace16)
        .background(M.surfacePrimary, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16))
        .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner16).strokeBorder(M.borderSubtle, lineWidth: R.stroke1Px))
        .accessibilityElement(children: .combine)
    }

    private var planCard: some View {
        VStack(spacing: 0) {
            HStack {
                POPPartnerLockup(height: 9)
                Spacer()
                POPVerifiedTag(text: "Active")
            }
            .padding(.bottom, 14)
            infoRow("Plan ID") {
                Button {
                    UIPasteboard.general.string = flow.planID
                    copied = true
                } label: {
                    HStack(spacing: R.spacingSpace4) {
                        Text(flow.planID).monospaced()
                        Image(systemName: copied ? "checkmark" : "doc.on.doc").font(.system(size: 11))
                    }
                    .foregroundStyle(M.textPrimary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Plan ID \(flow.planID). Copy")
                .sensoryFeedback(.success, trigger: copied)
            }
            infoRow("You shop for") { Text(rupees(flow.worth)).foregroundStyle(C.gold) }
            infoRow("Shop window") {
                Text("\(POPDate.short(flow.maturity)) – \(POPDate.full(flow.redeemEnd))").foregroundStyle(M.textPrimary)
            }
            infoRow("Nominee", last: true) {
                Text(flow.nomineeName.isEmpty ? "—" : flow.nomineeName).foregroundStyle(M.textPrimary)
            }
        }
        .padding(R.spacingSpace16)
        .background(
            LinearGradient(colors: [C.plumSurface, M.surfacePrimary], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16)
        )
        .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner16).strokeBorder(C.gold.opacity(0.25), lineWidth: R.stroke1Px))
    }

    private func infoRow<V: View>(_ label: String, last: Bool = false, @ViewBuilder value: () -> V) -> some View {
        HStack {
            Text(label).foregroundStyle(M.textSecondary)
            Spacer()
            value().fontWeight(.semibold)
        }
        .font(POPFont.row)
        .padding(.vertical, 10)
        .overlay(alignment: .bottom) {
            if !last { Rectangle().fill(M.borderSubtle).frame(height: R.stroke1Px) }
        }
    }

    private var nextSteps: some View {
        VStack(spacing: R.spacingSpace12) {
            step("square.stack.3d.up.fill", "Track it in Profile › Programs", "Payments, receipts and your shop window, in one place")
            step("bell.badge.fill", "Reminders before every instalment", "A day before, so the bonus stays safe")
        }
    }

    private func step(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(spacing: R.spacingSpace12) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(C.bonus)
                .frame(width: 32, height: 32)
                .background(C.bonusSurface, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(POPFont.emphasis).foregroundStyle(M.textPrimary)
                Text(detail).font(POPFont.body).foregroundStyle(M.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Banner") {
    PalmonasPOPBanner {}.preferredColorScheme(.dark)
}

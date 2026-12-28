import SwiftUI

// MARK: - Block and report menu

extension View {
    /// Adds a toolbar menu for blocking or reporting someone.
    func safetyActions(userId: String, userName: String) -> some View {
        modifier(SafetyActions(userId: userId, userName: userName))
    }
}

struct SafetyActions: ViewModifier {
    let userId: String
    let userName: String

    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var blockStore = BlockStore.shared
    @State private var showReport = false
    @State private var showBlockConfirmation = false
    @State private var showError = false

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !userId.isEmpty && userId != authViewModel.currentUser?.id {
                        Menu {
                            Button {
                                showReport = true
                            } label: {
                                Label("Report", systemImage: "flag")
                            }
                            if blockStore.isBlocked(userId) {
                                Button {
                                    Task { await unblock() }
                                } label: {
                                    Label("Unblock", systemImage: "hand.raised.slash")
                                }
                            } else {
                                Button(role: .destructive) {
                                    showBlockConfirmation = true
                                } label: {
                                    Label("Block", systemImage: "hand.raised")
                                }
                            }
                        } label: {
                            Label("Safety options", systemImage: "ellipsis.circle")
                        }
                    }
                }
            }
            .sheet(isPresented: $showReport) {
                ReportSheet(userId: userId, userName: userName)
                    .environmentObject(authViewModel)
            }
            .alert("Block \(userName)?", isPresented: $showBlockConfirmation) {
                Button("Block", role: .destructive) {
                    Task { await block() }
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("You won't be able to message each other, and you won't see them or their rooms in RoomMatch. They aren't told.")
            }
            .alert("That didn't work", isPresented: $showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("The change could not be saved. Please try again.")
            }
    }

    private func block() async {
        do {
            try await blockStore.block(userId: userId, name: userName)
        } catch {
            showError = true
        }
    }

    private func unblock() async {
        do {
            try await blockStore.unblock(userId: userId)
        } catch {
            showError = true
        }
    }
}

// MARK: - Report form

struct ReportSheet: View {
    let userId: String
    let userName: String
    var roomId: String? = nil

    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var blockStore = BlockStore.shared
    @Environment(\.dismiss) var dismiss

    @State private var reason: ReportReason?
    @State private var details = ""
    @State private var alsoBlock = false
    @State private var isSending = false
    @State private var isSent = false
    /// Stops a retry from sending the same report twice when only the block failed
    @State private var hasReported = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Group {
                if isSent {
                    ContentUnavailableView(
                        "Report Sent",
                        systemImage: "checkmark.circle",
                        description: Text("Thank you for telling us.")
                    )
                } else {
                    form
                }
            }
            .navigationTitle(roomId == nil ? "Report \(userName)" : "Report Room")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if !isSent {
                        Button("Cancel") { dismiss() }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSent {
                        Button("Done") { dismiss() }
                    } else {
                        Button("Send") {
                            Task { await send() }
                        }
                        .disabled(reason == nil || isSending)
                    }
                }
            }
        }
    }

    private var form: some View {
        Form {
            Section("What happened?") {
                Picker("Reason", selection: $reason) {
                    Text("Choose").tag(ReportReason?.none)
                    ForEach(ReportReason.allCases, id: \.self) { Text($0.rawValue).tag(ReportReason?.some($0)) }
                }
                .pickerStyle(.navigationLink)

                TextField("Details (optional)", text: $details, axis: .vertical)
                    .lineLimit(3...8)
            }

            Section {
                if !blockStore.isBlocked(userId) {
                    Toggle("Also block \(userName)", isOn: $alsoBlock)
                }
            } footer: {
                Text("\(userName) isn't told about your report. If you are in immediate danger, call 999.")
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
    }

    private func send() async {
        guard let reason, let reporterId = authViewModel.currentUser?.id else { return }
        isSending = true
        errorMessage = nil
        defer { isSending = false }

        do {
            if !hasReported {
                try await FirebaseService.shared.submitReport(UserReport(
                    reporterId: reporterId,
                    reportedUserId: userId,
                    roomId: roomId,
                    reason: reason,
                    details: details.trimmingCharacters(in: .whitespacesAndNewlines)
                ))
                hasReported = true
            }
            // Last, because blocking a room's owner also closes the room this form was opened from
            if alsoBlock {
                try await blockStore.block(userId: userId, name: userName)
            }
            isSent = true
        } catch {
            errorMessage = hasReported
                ? "Your report was sent, but \(userName) could not be blocked. Please try again."
                : "Your report could not be sent. Please try again."
        }
    }
}

// MARK: - Blocked people

struct BlockedUsersView: View {
    @ObservedObject var blockStore = BlockStore.shared
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if blockStore.blockedUsers.isEmpty {
                ContentUnavailableView(
                    "No One Blocked",
                    systemImage: "hand.raised",
                    description: Text("You can block someone from their profile or your chat with them.")
                )
            } else {
                List {
                    if let errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                    ForEach(blockStore.blockedUsers) { user in
                        HStack {
                            Text(user.name)
                            Spacer()
                            Button("Unblock") {
                                Task { await unblock(user) }
                            }
                            .foregroundColor(.indigo)
                        }
                    }
                }
            }
        }
        .navigationTitle("Blocked People")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func unblock(_ user: BlockedUser) async {
        errorMessage = nil
        do {
            try await blockStore.unblock(userId: user.id)
        } catch {
            errorMessage = "\(user.name) could not be unblocked. Please try again."
        }
    }
}

// MARK: - Payment reminders in chat

struct VisitFirstBanner: View {
    var body: some View {
        Label("Visit the room and meet in person before you pay anything.", systemImage: "shield.lefthalf.filled")
            .font(.caption)
            .foregroundColor(.indigo)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.indigo.opacity(0.08))
    }
}

/// Shown under a received message that seems to be about money.
struct PaymentCaution: View {
    var body: some View {
        Label("Don't send money until you have seen the room.", systemImage: "exclamationmark.triangle.fill")
            .font(.caption)
            .foregroundColor(.orange)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
    }
}

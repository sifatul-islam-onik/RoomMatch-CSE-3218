import SwiftUI

// MARK: - Full details

/// Everything the owner has stated about a room, with the gaps shown openly.
struct RoomDetailsView: View {
    let room: Room
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) var dismiss
    @State private var showReport = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    row("Monthly rent", room.price.taka)
                    row("Monthly bills", billsText)
                    row("Advance", advanceText)
                    if let cost = room.moveInCost {
                        row("Total to move in", cost.taka + (room.monthlyBills == nil ? " + bills" : ""))
                            .bold()
                    }
                } header: {
                    Text("Cost")
                } footer: {
                    if room.asksForLargeAdvance {
                        LargeAdvanceWarning()
                    } else if room.moveInCost != nil {
                        Text("The total is the first month's rent and bills plus the advance.")
                    }
                }

                Section("The place") {
                    row("Type", room.type?.rawValue)
                    row("Welcomes", room.welcomes.isEmpty ? nil : room.welcomes.map { $0.rawValue }.joined(separator: ", "))
                    row("Gate closes", room.gateClosing?.rawValue)
                    row("Guests", room.guests?.rawValue)
                }

                if !room.description.isEmpty {
                    Section("Description") {
                        Text(room.description)
                    }
                }

                Section {
                    row("Last confirmed", room.confirmedAt.formatted(date: .abbreviated, time: .omitted))
                } footer: {
                    Text("These details come from the person who posted the room and have not been checked. Ask about anything not stated, and visit before you pay.")
                }

                if room.ownerId != authViewModel.currentUser?.id {
                    Section {
                        Button(role: .destructive) {
                            showReport = true
                        } label: {
                            Label("Report this room", systemImage: "flag")
                        }
                    }
                }
            }
            .sheet(isPresented: $showReport) {
                ReportSheet(userId: room.ownerId, userName: room.ownerName, roomId: room.id)
                    .environmentObject(authViewModel)
            }
            .navigationTitle(room.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var billsText: String? {
        guard let bills = room.monthlyBills else { return nil }
        return bills == 0 ? "Included in rent" : "About \(bills.taka)"
    }

    private var advanceText: String? {
        guard let months = room.advanceMonths else { return nil }
        if months == 0 { return "None" }
        return "\((room.price * Double(months)).taka) (\(months) month\(months == 1 ? "" : "s"))"
    }

    private func row(_ label: String, _ value: String?) -> some View {
        HStack(alignment: .top) {
            Text(label)
            Spacer()
            Text(value ?? "Not stated")
                .foregroundColor(value == nil ? .secondary : .primary)
                .multilineTextAlignment(.trailing)
        }
    }
}

struct LargeAdvanceWarning: View {
    var body: some View {
        Label(
            "Asks for more than one month's advance. The rent control law generally allows only one.",
            systemImage: "exclamationmark.triangle.fill"
        )
        .font(.caption)
        .foregroundColor(.orange)
    }
}

// MARK: - Form fields used when posting or editing a room

struct RoomDetailsForm: View {
    @ObservedObject var viewModel: AddRoomViewModel

    var body: some View {
        VStack(spacing: 14) {
            pickerRow("Type") {
                Picker("Type", selection: $viewModel.type) {
                    Text("Choose").tag(RoomType?.none)
                    ForEach(RoomType.allCases, id: \.self) { Text($0.rawValue).tag(RoomType?.some($0)) }
                }
            }

            pickerRow("Advance") {
                Picker("Advance", selection: $viewModel.advanceMonths) {
                    Text("Choose").tag(Int?.none)
                    Text("None").tag(Int?.some(0))
                    ForEach(1...6, id: \.self) { months in
                        Text("\(months) month\(months == 1 ? "" : "s")").tag(Int?.some(months))
                    }
                }
            }
            if (viewModel.advanceMonths ?? 0) > 1 {
                LargeAdvanceWarning()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            RMTextField(label: "Monthly bills (৳), 0 if included", text: $viewModel.monthlyBills, icon: "bolt", keyboard: .decimalPad)

            VStack(alignment: .leading, spacing: 8) {
                Text("Who is welcome?")
                HStack(spacing: 8) {
                    ForEach(TenantType.allCases, id: \.self) { tenant in
                        let isOn = viewModel.welcomes.contains(tenant)
                        Button(tenant.rawValue) { viewModel.toggle(tenant) }
                            .font(.subheadline)
                            .foregroundColor(isOn ? .white : .indigo)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(isOn ? Color.indigo : Color.indigo.opacity(0.1))
                            .cornerRadius(20)
                            .accessibilityAddTraits(isOn ? .isSelected : [])
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Color(.systemGray6))
            .cornerRadius(12)

            pickerRow("Gate closes") {
                Picker("Gate closes", selection: $viewModel.gateClosing) {
                    Text("Not stated").tag(GateClosing?.none)
                    ForEach(GateClosing.allCases, id: \.self) { Text($0.rawValue).tag(GateClosing?.some($0)) }
                }
            }

            pickerRow("Guests") {
                Picker("Guests", selection: $viewModel.guests) {
                    Text("Not stated").tag(GuestRule?.none)
                    ForEach(GuestRule.allCases, id: \.self) { Text($0.rawValue).tag(GuestRule?.some($0)) }
                }
            }
        }
    }

    private func pickerRow<Content: View>(_ label: String, @ViewBuilder picker: () -> Content) -> some View {
        HStack {
            Text(label)
            Spacer()
            picker()
                .labelsHidden()
                .pickerStyle(.menu)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

// MARK: - Owner tools

/// Tells the owner whether other people can see the room, and lets them change that.
struct RoomAvailabilityControl: View {
    let room: Room
    let onChange: (Bool) async -> Void
    @State private var isSaving = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(statusText)
                .font(.caption)
                .foregroundColor(room.isListed() ? .secondary : .orange)

            HStack(spacing: 8) {
                if room.isAvailable {
                    button("Still available", isAvailable: true)
                    button("Mark as taken", isAvailable: false)
                } else {
                    button("Make available again", isAvailable: true)
                }
            }
            .disabled(isSaving)
        }
    }

    private var statusText: String {
        if !room.isAvailable { return "Marked as taken. Other people can't see it." }
        let days = room.daysLeft()
        if days == 0 { return "Hidden, because it wasn't confirmed for \(Room.daysListed) days. Is it still available?" }
        return "Visible for \(days) more day\(days == 1 ? "" : "s") unless you confirm it again."
    }

    private func button(_ title: String, isAvailable: Bool) -> some View {
        Button {
            Task {
                isSaving = true
                await onChange(isAvailable)
                isSaving = false
            }
        } label: {
            Text(title)
                .font(.subheadline.bold())
                .foregroundColor(.indigo)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .padding(10)
                .background(Color.indigo.opacity(0.1))
                .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }
}

/// The signed-in user's own rooms, including ones hidden from everyone else.
struct MyRoomsSection: View {
    let ownerId: String
    @State private var rooms: [Room] = []
    @State private var hasLoaded = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("My Rooms")
                .font(.caption.bold())
                .foregroundColor(.secondary)
                .textCase(.uppercase)
                .padding(.horizontal, 4)

            ForEach(rooms) { room in
                VStack(alignment: .leading, spacing: 10) {
                    UserRoomCard(room: room)
                    RoomAvailabilityControl(room: room) { isAvailable in
                        await setAvailability(room, isAvailable: isAvailable)
                    }
                }
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.red)
            } else if hasLoaded && rooms.isEmpty {
                Text("Rooms you post will appear here.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .task { await load() }
    }

    private func load() async {
        do {
            rooms = try await FirebaseService.shared.fetchRooms(by: ownerId)
                .sorted { $0.createdAt > $1.createdAt }
            errorMessage = nil
        } catch {
            errorMessage = "Your rooms could not be loaded."
        }
        hasLoaded = true
    }

    private func setAvailability(_ room: Room, isAvailable: Bool) async {
        do {
            try await FirebaseService.shared.setAvailability(roomId: room.id, isAvailable: isAvailable)
            await load()
        } catch {
            errorMessage = "That change could not be saved. Please try again."
        }
    }
}

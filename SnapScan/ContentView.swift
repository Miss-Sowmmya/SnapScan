import SwiftUI
import PhotosUI
import Vision
import UIKit

struct ReceiptItem: Identifiable, Hashable {
    let id = UUID()
    var merchant: String
    var category: String
    var amount: Double
    var purchaseDate: Date
    var warrantyMonths: Int
    var notes: String
    var receiptImageData: Data?

    var warrantyExpiry: Date {
        Calendar.current.date(byAdding: .month, value: warrantyMonths, to: purchaseDate) ?? purchaseDate
    }

    var daysRemaining: Int {
        Calendar.current.dateComponents(
            [.day],
            from: Calendar.current.startOfDay(for: Date()),
            to: Calendar.current.startOfDay(for: warrantyExpiry)
        ).day ?? 0
    }

    var status: WarrantyStatus {
        if daysRemaining < 0 { return .expired }
        if daysRemaining <= 30 { return .expiringSoon }
        return .active
    }
}

enum WarrantyStatus: String, CaseIterable, Identifiable {
    case active = "Active"
    case expiringSoon = "Expiring Soon"
    case expired = "Expired"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .active: return .green
        case .expiringSoon: return .orange
        case .expired: return .red
        }
    }
}

struct ContentView: View {
    @State private var items: [ReceiptItem] = [
        ReceiptItem(
            merchant: "Apple Store (BKC / Online)",
            category: "Electronics",
            amount: 99900.00,
            purchaseDate: Calendar.current.date(byAdding: .month, value: -11, to: Date()) ?? Date(),
            warrantyMonths: 12,
            notes: "MacBook Air charger & AppleCare+"
        ),
        ReceiptItem(
            merchant: "Sony Center",
            category: "Audio",
            amount: 29990.00,
            purchaseDate: Calendar.current.date(byAdding: .month, value: -4, to: Date()) ?? Date(),
            warrantyMonths: 12,
            notes: "WH-1000XM5 Headphones"
        ),
        ReceiptItem(
            merchant: "Croma",
            category: "Home",
            amount: 14999.00,
            purchaseDate: Calendar.current.date(byAdding: .month, value: -14, to: Date()) ?? Date(),
            warrantyMonths: 12,
            notes: "Desk lamp & monitor stand"
        )
    ]

    @State private var searchText = ""
    @State private var selectedFilter: WarrantyStatus? = nil
    @State private var showingAddSheet = false

    private var filteredItems: [ReceiptItem] {
        items.filter { item in
            let matchesSearch = searchText.isEmpty ||
                item.merchant.localizedCaseInsensitiveContains(searchText) ||
                item.category.localizedCaseInsensitiveContains(searchText) ||
                item.notes.localizedCaseInsensitiveContains(searchText)
            let matchesFilter = selectedFilter == nil || item.status == selectedFilter
            return matchesSearch && matchesFilter
        }
        .sorted { $0.warrantyExpiry < $1.warrantyExpiry }
    }

    private var totalTrackedValue: Double {
        items.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Tracked Receipts")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("\(items.count)")
                                .font(.title2.bold())
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("Total Value")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(totalTrackedValue, format: .currency(code: "INR"))
                                .font(.title2.bold())
                        }
                    }
                    .padding(.vertical, 4)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            FilterChip(title: "All", isSelected: selectedFilter == nil) {
                                selectedFilter = nil
                            }
                            ForEach(WarrantyStatus.allCases) { status in
                                FilterChip(title: status.rawValue, isSelected: selectedFilter == status) {
                                    selectedFilter = (selectedFilter == status) ? nil : status
                                }
                            }
                        }
                    }
                }

                Section("Warranties & Receipts") {
                    if filteredItems.isEmpty {
                        ContentUnavailableView(
                            "No Receipts Found",
                            systemImage: "doc.text.magnifyingglass",
                            description: Text("Try adjusting your search or tap + to upload & scan a receipt.")
                        )
                    } else {
                        ForEach(filteredItems) { item in
                            NavigationLink(destination: ReceiptDetailView(item: item)) {
                                ReceiptRowView(item: item)
                            }
                        }
                        .onDelete(perform: deleteItems)
                    }
                }
            }
            .navigationTitle("SnapScan")
            .searchable(text: $searchText, prompt: "Search merchant, category, notes")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                AddReceiptView { newItem in
                    items.insert(newItem, at: 0)
                }
            }
        }
    }

    private func deleteItems(at offsets: IndexSet) {
        let idsToDelete = offsets.map { filteredItems[$0].id }
        items.removeAll { idsToDelete.contains($0.id) }
    }
}

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.accentColor : Color.secondary.opacity(0.15))
                .foregroundStyle(isSelected ? .white : .primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct ReceiptRowView: View {
    let item: ReceiptItem

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.merchant)
                    .font(.headline)
                Text("\(item.category) • Expires \(item.warrantyExpiry.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(item.amount, format: .currency(code: "INR"))
                    .font(.subheadline.weight(.semibold))
                Text(item.status == .expired ? "Expired" : "\(item.daysRemaining)d left")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(item.status.color.opacity(0.15))
                    .foregroundStyle(item.status.color)
                    .clipShape(Capsule())
            }
        }
        .padding(.vertical, 2)
    }
}

struct ReceiptDetailView: View {
    let item: ReceiptItem

    var body: some View {
        Form {
            if let data = item.receiptImageData, let uiImage = UIImage(data: data) {
                Section("Receipt Image") {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 280)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }

            Section("Receipt Summary") {
                LabeledContent("Merchant", value: item.merchant)
                LabeledContent("Category", value: item.category)
                LabeledContent("Amount") {
                    Text(item.amount, format: .currency(code: "INR"))
                }
            }

            Section("Warranty Status") {
                LabeledContent("Purchase Date", value: item.purchaseDate.formatted(date: .long, time: .omitted))
                LabeledContent("Warranty Length", value: "\(item.warrantyMonths) months")
                LabeledContent("Expiry Date", value: item.warrantyExpiry.formatted(date: .long, time: .omitted))
                LabeledContent("Status") {
                    Text(item.status.rawValue)
                        .foregroundStyle(item.status.color)
                        .bold()
                }
            }

            if !item.notes.isEmpty {
                Section("Notes") {
                    Text(item.notes)
                }
            }
        }
        .navigationTitle(item.merchant)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AddReceiptView: View {
    @Environment(\.dismiss) private var dismiss
    var onSave: (ReceiptItem) -> Void

    @State private var merchant = ""
    @State private var category = "Electronics"
    @State private var amountText = ""
    @State private var purchaseDate = Date()
    @State private var warrantyMonths = 12
    @State private var notes = ""

    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var receiptImageData: Data? = nil
    @State private var isScanning = false
    @State private var scanStatusMessage: String? = nil

    private let categories = ["Electronics", "Audio", "Home", "Appliances", "Other"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Upload & Scan Receipt") {
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Label("Upload Receipt Photo", systemImage: "photo.on.rectangle.angled")
                    }

                    Button {
                        scanSampleReceipt()
                    } label: {
                        Label("Demo: Scan Sample Receipt (INR)", systemImage: "doc.text.viewfinder")
                    }

                    if isScanning {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Scanning text with Vision OCR...")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } else if let status = scanStatusMessage {
                        Text(status)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if let data = receiptImageData, let uiImage = UIImage(data: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 200)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }

                Section("Details") {
                    TextField("Merchant Name", text: $merchant)
                    Picker("Category", selection: $category) {
                        ForEach(categories, id: \.self) { cat in
                            Text(cat)
                        }
                    }
                    TextField("Amount in ₹ (e.g. 4999.00)", text: $amountText)
                        .keyboardType(.decimalPad)
                }

                Section("Warranty") {
                    DatePicker("Purchase Date", selection: $purchaseDate, displayedComponents: .date)
                    Stepper("Duration: \(warrantyMonths) months", value: $warrantyMonths, in: 1...60)
                }

                Section("Notes") {
                    TextField("Serial number, store location, etc.", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("Add Receipt")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        await MainActor.run {
                            self.receiptImageData = data
                        }
                        scanImageWithVision(image)
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let cleanedAmount = amountText.replacingOccurrences(of: ",", with: "")
                        let amount = Double(cleanedAmount) ?? 0
                        let newItem = ReceiptItem(
                            merchant: merchant.trimmingCharacters(in: .whitespaces),
                            category: category,
                            amount: amount,
                            purchaseDate: purchaseDate,
                            warrantyMonths: warrantyMonths,
                            notes: notes.trimmingCharacters(in: .whitespaces),
                            receiptImageData: receiptImageData
                        )
                        onSave(newItem)
                        dismiss()
                    }
                    .disabled(merchant.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func scanImageWithVision(_ image: UIImage) {
        guard let cgImage = image.cgImage else {
            scanStatusMessage = "Could not read image data."
            return
        }

        isScanning = true
        scanStatusMessage = nil

        let request = VNRecognizeTextRequest { request, error in
            DispatchQueue.main.async {
                self.isScanning = false
                if let error = error {
                    self.scanStatusMessage = "Scan error: \(error.localizedDescription)"
                    return
                }
                guard let observations = request.results as? [VNRecognizedTextObservation], !observations.isEmpty else {
                    self.scanStatusMessage = "No readable text found. You can enter details manually."
                    return
                }

                let lines = observations.compactMap { $0.topCandidates(1).first?.string }
                self.parseReceiptLines(lines)
                self.scanStatusMessage = "Scanned \(lines.count) lines. Please verify fields below."
            }
        }
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true

        DispatchQueue.global(qos: .userInitiated).async {
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                DispatchQueue.main.async {
                    self.isScanning = false
                    self.scanStatusMessage = "OCR failed: \(error.localizedDescription)"
                }
            }
        }
    }

    private func parseReceiptLines(_ lines: [String]) {
        if merchant.isEmpty, let firstValid = lines.first(where: { $0.trimmingCharacters(in: .whitespaces).count > 2 }) {
            merchant = firstValid.trimmingCharacters(in: .whitespaces)
        }

        // Matches ₹, Rs., INR, or plain decimal prices (including Indian/international commas)
        let amountPattern = #"(?:₹|Rs\.?|INR)?\s?(\d{1,3}(?:,\d{2,3})*(?:\.\d{2}))"#
        if let regex = try? NSRegularExpression(pattern: amountPattern, options: .caseInsensitive) {
            var foundAmounts: [Double] = []
            for line in lines {
                let nsLine = line as NSString
                let matches = regex.matches(in: line, range: NSRange(location: 0, length: nsLine.length))
                for match in matches {
                    let raw = nsLine.substring(with: match.range(at: 1)).replacingOccurrences(of: ",", with: "")
                    if let value = Double(raw) {
                        foundAmounts.append(value)
                    }
                }
            }
            if let maxAmount = foundAmounts.max() {
                amountText = String(format: "%.2f", maxAmount)
            }
        }

        notes = lines.prefix(6).joined(separator: "\n")
    }

    private func scanSampleReceipt() {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 600, height: 360))
        let image = renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 600, height: 360))

            let text = """
            RELIANCE DIGITAL
            MG Road, Puducherry
            Date: Dec 23, 2026
            Item: USB-C Hub Pro
            Subtotal: Rs. 3999.00
            Total: Rs. 4718.82
            """
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedSystemFont(ofSize: 26, weight: .regular),
                .foregroundColor: UIColor.black
            ]
            text.draw(in: CGRect(x: 40, y: 40, width: 520, height: 280), withAttributes: attrs)
        }
        receiptImageData = image.pngData()
        scanImageWithVision(image)
    }
}

#Preview {
    ContentView()
}

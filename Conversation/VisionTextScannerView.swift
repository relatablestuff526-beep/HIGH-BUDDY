import SwiftUI
import PhotosUI
import Vision

/// On-device Apple Vision text & scene recognizer.
/// Extracts text or visual labels completely offline so users can discuss a book page, sign, or photo with Buddy.
public struct VisionTextScannerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    public let onSendPrompt: (String) -> Void

    @State private var selectedItem: PhotosPickerItem?
    @State private var previewImage: UIImage?
    @State private var recognizedText: String = ""
    @State private var detectedLabels: [String] = []
    @State private var isAnalyzing = false
    @State private var errorMessage: String?

    public init(onSendPrompt: @escaping (String) -> Void) {
        self.onSendPrompt = onSendPrompt
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("100% On-Device Apple Vision", systemImage: "eye.circle.fill")
                                .font(HBTypography.cardTitle)
                                .foregroundStyle(HBTheme.cyan)
                            Text("Pick any photo from your library — like a book quote, funny sign, vinyl cover, or cozy scene. Vision reads text and objects directly on your iPhone without uploading anything.")
                                .font(.footnote)
                                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                        }
                    }

                    PhotosPicker(selection: $selectedItem, matching: .images) {
                        HStack(spacing: 10) {
                            Image(systemName: "photo.on.rectangle.angled")
                            Text(previewImage == nil ? "Choose Photo to Analyze" : "Choose Another Photo")
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 16).fill(HBTheme.violet))
                    }
                    .onChange(of: selectedItem) { _, newValue in
                        guard let newValue else { return }
                        Task { await analyzePickedPhoto(newValue) }
                    }

                    if let previewImage {
                        Image(uiImage: previewImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }

                    if isAnalyzing {
                        HBLoadingView("Running on-device Vision analysis...")
                    }

                    if let errorMessage {
                        HBErrorBanner(message: errorMessage, retryTitle: nil, onRetry: nil)
                    }

                    if !recognizedText.isEmpty {
                        GlassCard {
                            VStack(alignment: .leading, spacing: 10) {
                                Label("Recognized Text", systemImage: "text.viewfinder")
                                    .font(HBTypography.cardTitle)
                                    .foregroundStyle(HBTheme.emerald)
                                Text(recognizedText)
                                    .font(.footnote)
                                    .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                    .textSelection(.enabled)
                                Button {
                                    onSendPrompt("I scanned this text with on-device Vision — what do you think about it?\n\n\"\(recognizedText)\"")
                                    dismiss()
                                } label: {
                                    Label("Discuss Text with Buddy", systemImage: "paperplane.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(HBTheme.emerald))
                                }
                            }
                        }
                    }

                    if !detectedLabels.isEmpty {
                        GlassCard {
                            VStack(alignment: .leading, spacing: 10) {
                                Label("Visual Scene Tags", systemImage: "sparkles")
                                    .font(HBTypography.cardTitle)
                                    .foregroundStyle(HBTheme.violet)
                                Text(detectedLabels.joined(separator: " • "))
                                    .font(.footnote)
                                    .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                Button {
                                    onSendPrompt("I showed you a photo with these elements: \(detectedLabels.joined(separator: ", ")). Tell me something fun or creative inspired by that!")
                                    dismiss()
                                } label: {
                                    Label("Chat About Scene with Buddy", systemImage: "bubble.left.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(HBTheme.cyan))
                                }
                            }
                        }
                    }
                }
                .padding()
            }
            .background(AmbientGradientBackground(palette: .cyanNebula))
            .navigationTitle("Vision Scanner")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func analyzePickedPhoto(_ item: PhotosPickerItem) async {
        isAnalyzing = true
        errorMessage = nil
        recognizedText = ""
        detectedLabels = []

        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let cgImage = image.cgImage else {
                errorMessage = "Couldn't read that photo. Please try a standard JPEG or PNG image."
                isAnalyzing = false
                return
            }
            previewImage = image

            let result = try await Task.detached(priority: .userInitiated) { () -> (String, [String]) in
                let textRequest = VNRecognizeTextRequest()
                textRequest.recognitionLevel = .accurate
                textRequest.usesLanguageCorrection = true

                let classifyRequest = VNClassifyImageRequest()
                let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
                try handler.perform([textRequest, classifyRequest])

                let lines = (textRequest.results ?? [])
                    .compactMap { $0.topCandidates(1).first?.string }
                let joinedText = lines.joined(separator: "\n")

                let tags = (classifyRequest.results ?? [])
                    .filter { $0.confidence > 0.25 }
                    .prefix(6)
                    .map { $0.identifier.replacingOccurrences(of: "_", with: " ") }

                return (joinedText, Array(tags))
            }.value

            recognizedText = result.0
            detectedLabels = result.1
            if recognizedText.isEmpty && detectedLabels.isEmpty {
                errorMessage = "Vision didn't spot clear text or prominent objects in this photo."
            }
        } catch {
            errorMessage = "On-device Vision analysis failed: \(error.localizedDescription)"
        }
        isAnalyzing = false
    }
}

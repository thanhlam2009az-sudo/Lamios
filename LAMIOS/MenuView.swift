import SwiftUI
import UniformTypeIdentifiers

@main
struct LAMIOSApp: App {
    var body: some Scene {
        WindowGroup { LAMIOSHome().preferredColorScheme(.dark) }
    }
}

struct LAMIOSHome: View {
    @State private var showImporter = false
    @State private var showAlert = false
    @State private var alertText = ""
    @State private var files: [URL] = []
    @State private var selectedShare: URL?
    @State private var showShare = false

    private var documents: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.black, Color(red: 0.16, green: 0.015, blue: 0.035)],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("LAMIOS").font(.system(size: 34, weight: .black, design: .rounded)).tracking(2)
                            Text("TOOLS • FILE MANAGER").font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(.white.opacity(0.55))
                        }
                        Spacer()
                        Image(systemName: "square.stack.3d.up.fill").font(.system(size: 24)).foregroundStyle(.red)
                            .frame(width: 52, height: 52).background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 15))
                    }

                    actionCard(title: "Import .3105 file", detail: "Add a package to LAMIOS file storage", icon: "square.and.arrow.down", color: .red) {
                        showImporter = true
                    }
                    actionCard(title: "Open Free Fire", detail: "Launch the installed Free Fire app", icon: "gamecontroller.fill", color: .orange) {
                        if let url = URL(string: "freefireth://") {
                            UIApplication.shared.open(url) { success in
                                if !success {
                                    alertText = "Free Fire could not be opened. Make sure it is installed."
                                    showAlert = true
                                }
                            }
                        }
                    }
                    actionCard(title: "Clear LAMIOS temporary files", detail: "Only clears this app's own cache", icon: "trash", color: .pink) {
                        clearOwnCache()
                    }

                    HStack {
                        Text("MY FILES").font(.system(size: 12, weight: .bold, design: .monospaced)).foregroundStyle(.white.opacity(0.65))
                        Spacer()
                        Button { refreshFiles() } label: { Image(systemName: "arrow.clockwise").foregroundStyle(.red) }
                    }
                    .padding(.top, 4)

                    VStack(spacing: 0) {
                        if files.isEmpty {
                            Text("No imported files yet")
                                .font(.system(size: 13)).foregroundStyle(.white.opacity(0.45))
                                .frame(maxWidth: .infinity).padding(22)
                        } else {
                            ForEach(files, id: \.absoluteString) { file in
                                HStack(spacing: 12) {
                                    Image(systemName: "doc.zipper").foregroundStyle(.red)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(file.lastPathComponent).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                                        Text(fileSize(file)).font(.system(size: 10, design: .monospaced)).foregroundStyle(.white.opacity(0.45))
                                    }
                                    Spacer()
                                    Button {
                                        selectedShare = file
                                        showShare = true
                                    } label: { Image(systemName: "square.and.arrow.up").foregroundStyle(.white.opacity(0.8)) }
                                    Button {
                                        deleteFile(file)
                                    } label: { Image(systemName: "trash").foregroundStyle(.red) }
                                }
                                .padding(13)
                                if file != files.last { Divider().overlay(.white.opacity(0.08)) }
                            }
                        }
                    }
                    .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.08)))

                    Text("LAMIOS • Independent utility app • No license key")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.35))
                        .padding(.top, 8)
                }
                .padding(.horizontal, 18).padding(.top, 24).padding(.bottom, 18)
            }
        }
        .onAppear(perform: refreshFiles)
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.item], allowsMultipleSelection: true) { result in
            importFiles(result)
        }
        .alert("LAMIOS", isPresented: $showAlert) {
            Button("OK", role: .cancel) {}
        } message: { Text(alertText) }
        .sheet(isPresented: $showShare) {
            if let selectedShare { ShareSheet(items: [selectedShare]) }
        }
    }

    private func actionCard(title: String, detail: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 13) {
                Image(systemName: icon).font(.system(size: 18, weight: .semibold)).foregroundStyle(color)
                    .frame(width: 40, height: 40).background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                    Text(detail).font(.system(size: 11)).foregroundStyle(.white.opacity(0.5))
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundStyle(.white.opacity(0.35))
            }
            .padding(14).background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.08)))
        }.buttonStyle(.plain)
    }

    private func importFiles(_ result: Result<[URL], Error>) {
        do {
            for source in try result.get() {
                let accessed = source.startAccessingSecurityScopedResource()
                defer { if accessed { source.stopAccessingSecurityScopedResource() } }
                let target = uniqueDestination(source.lastPathComponent)
                try FileManager.default.copyItem(at: source, to: target)
            }
            refreshFiles()
            alertText = "Files imported into LAMIOS storage."
            showAlert = true
        } catch {
            alertText = "Import failed: \(error.localizedDescription)"
            showAlert = true
        }
    }

    private func uniqueDestination(_ name: String) -> URL {
        var target = documents.appendingPathComponent(name)
        var n = 2
        while FileManager.default.fileExists(atPath: target.path) {
            let stem = (name as NSString).deletingPathExtension
            let ext = (name as NSString).pathExtension
            target = documents.appendingPathComponent("\(stem)-\(n)" + (ext.isEmpty ? "" : ".\(ext)"))
            n += 1
        }
        return target
    }

    private func refreshFiles() {
        files = ((try? FileManager.default.contentsOfDirectory(at: documents, includingPropertiesForKeys: [.fileSizeKey], options: [.skipsHiddenFiles])) ?? [])
            .filter { !$0.lastPathComponent.hasPrefix(".") }
            .sorted { $0.lastPathComponent.localizedCaseInsensitiveCompare($1.lastPathComponent) == .orderedAscending }
    }

    private func deleteFile(_ url: URL) {
        do { try FileManager.default.removeItem(at: url); refreshFiles() }
        catch { alertText = "Delete failed: \(error.localizedDescription)"; showAlert = true }
    }

    private func clearOwnCache() {
        let cache = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        do {
            let items = try FileManager.default.contentsOfDirectory(at: cache, includingPropertiesForKeys: nil)
            for item in items { try FileManager.default.removeItem(at: item) }
            alertText = "LAMIOS temporary cache cleared. Other apps and game data were not changed."
        } catch { alertText = "Could not clear cache: \(error.localizedDescription)" }
        showAlert = true
    }

    private func fileSize(_ url: URL) -> String {
        let bytes = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        return ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

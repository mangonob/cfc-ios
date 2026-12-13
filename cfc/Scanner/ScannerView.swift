import SwiftUI
import UniformTypeIdentifiers

struct ScannerView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @Environment(\.locale) private var systemLocale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("theme") private var theme = AppTheme.system
    @AppStorage("language") private var language = AppLanguage.system
    @State private var camera = CameraSession()
    @State private var state: CameraSession.State = .stopped
    @State private var scanner = ScannerState()
    @State private var locked = false

    var body: some View {
        let request = scanner.request(active: scenePhase == .active)
        let locale = language.locale(system: systemLocale)
        ReceiverScreen(
            reception: scanner.reception, mode: scanner.mode, lastMode: scanner.lastMode,
            canSwitchMode: scanner.canSwitchMode,
            toggleMode: { scanner.toggleMode() },
            openSettings: { scanner.openSettings() },
            togglePause: { scanner.togglePause() },
            cancelReception: { scanner.cancelReception() }
        ) {
            preview
        }
        .allowsHitTesting(!scanner.showingSettings)
        .accessibilityHidden(scanner.showingSettings)
        .overlay {
            if scanner.showingSettings {
                SettingsView(theme: $theme, language: $language) {
                    scanner.closeSettings()
                }
                .transition(.move(edge: .trailing))
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.24), value: scanner.showingSettings)
        .fileExporter(
            isPresented: $scanner.exporting, document: scanner.received,
            contentTypes: [scanner.received?.contentType ?? .data],
            defaultFilename: scanner.received?.name
        ) { result in
            if case .failure = result { scanner.failure = .export }
            scanner.finishExport()
        } onCancellation: {
            scanner.finishExport()
        }
        .alert(LocalizedStringKey(scanner.failure?.message ?? ""), isPresented: Binding(
            get: { scanner.failure != nil },
            set: { if !$0 { scanner.failure = nil } }
        )) {
            Button("确定", role: .cancel) {}
        }
        .environment(\.locale, locale)
        .environment(\.layoutDirection, locale.language.characterDirection == .rightToLeft ? .rightToLeft : .leftToRight)
        .preferredColorScheme(theme.colorScheme)
        .task(id: scanner.feed.id) { [feed = scanner.feed] in
            for await event in feed.events.stream {
                guard !Task.isCancelled, scanner.feed.id == feed.id else { return }
                scanner.handle(event)
            }
        }
        .task(id: request) { await updateCamera(request) }
        .task(id: scanner.reception.lastFrame) {
            guard let last = scanner.reception.lastFrame else {
                locked = false
                return
            }
            locked = true
            try? await Task.sleep(until: last + .milliseconds(500), clock: .continuous)
            if !Task.isCancelled { locked = false }
        }
        .onChange(of: scenePhase == .active && state == .running) { _, active in
            UIApplication.shared.isIdleTimerDisabled = active
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            Task { await camera.stop() }
        }
    }

    private var preview: some View {
        ZStack {
            CameraPreview(camera: camera, isRunning: state == .running)
                .opacity(state == .running ? 1 : 0)
                .accessibilityHidden(true)
            if state == .running {
                if scanner.reception.isPaused {
                    Color.black.opacity(0.48)
                }
                ScanGuide(locked: locked && !scanner.reception.isPaused)
            } else {
                cameraMessage
                    .foregroundStyle(.white)
            }
        }
    }

    @ViewBuilder private var cameraMessage: some View {
        switch state {
        case .denied:
            VStack {
                Text("相机访问已关闭")
                Button("打开设置") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
                .buttonStyle(.bordered)
            }
        case .restricted:
            Text("相机访问受限")
        case .unavailable:
            Text("相机不可用")
        case .running, .stopped:
            EmptyView()
        }
    }

    private func updateCamera(_ request: ScannerState.Request) async {
        guard !Task.isCancelled else { return }
        let result: CameraSession.State
        switch request {
        case .scan, .preview:
            result = await camera.start(feed: scanner.feed, previewOnly: request == .preview)
        case .suspend:
            scanner.resetTiming()
            await camera.suspend()
            result = .stopped
        case .stop:
            await camera.stop()
            result = .stopped
        }
        guard !Task.isCancelled else { return }
        state = result
    }
}

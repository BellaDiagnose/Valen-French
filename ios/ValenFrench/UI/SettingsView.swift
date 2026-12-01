import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var store: LearningStore
    let bottomInset: CGFloat

    @State private var base = ""
    @State private var token = ""
    @State private var importing = false
    @State private var exportURL: URL?
    @State private var importError: String?
    @State private var pendingArchive: Data?
    @State private var confirmingRestore = false

    var body: some View {
        let screen = store.screen
        ScrollView {
            VStack(spacing: 0) {
                profiles(screen)
                planSummary(screen)
                budget(screen)
                backup
                proxy
                textbook
                version(screen)
                Color.clear.frame(height: 16 + bottomInset)
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
        }
        .scrollIndicators(.hidden)
        .onAppear { base = store.profileBase }
    }

    // MARK: 档案

    private func profiles(_ screen: Screen) -> some View {
        Surface {
            VStack(alignment: .leading, spacing: 0) {
                Text("学习档案")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.ink)
                SubText("当前：\(screen.student) · 各自保存学习记录")
                    .padding(.top, 3)
                HStack(spacing: 8) {
                    ForEach(["Bella", "Valen"], id: \.self) { name in
                        Button(name) { store.changeStudent(name) }
                            .buttonStyle(name == screen.student
                                         ? AnyButtonStyle(PrimaryButtonStyle(full: true))
                                         : AnyButtonStyle(LightButtonStyle(full: true)))
                    }
                }
                .padding(.top, 10)
                Text("Valen 复用仓库现有四模块；小学内容尚未入库。")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                    .padding(.top, 8)
            }
        }
        .padding(.bottom, 14)
    }

    // MARK: 今日方案

    private func planSummary(_ screen: Screen) -> some View {
        Surface {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("今日方案 · 四模块")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.ink)
                    Spacer(minLength: 0)
                    Text(screen.todayKey)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                }

                HStack(spacing: 7) {
                    stat("\(screen.days)", "学习天")
                    stat("\(screen.totals.due)", "张到期")
                    stat("\(screen.totals.graduated)", "张固化")
                    stat("\(screen.streak)", "连续天")
                }
                .padding(.top, 10)

                VStack(spacing: 7) {
                    ForEach(screen.modules) { module in
                        HStack {
                            Text(module.name)
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.ink)
                            Spacer(minLength: 0)
                            Text("已学 \(module.studied)/\(module.total)")
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.sub)
                            Text("到期 \(module.due)")
                                .font(.system(size: 11))
                                .foregroundStyle(module.due > 0 ? Theme.orange : Theme.sub)
                        }
                    }
                }
                .padding(.top, 10)

                Rectangle().fill(Theme.line).frame(height: 0.5).padding(.vertical, 10)

                SubText(screen.totals.due > 0 ? "到期优先排，配当日新卡" : "今日按本地计划安排新卡")
            }
        }
        .padding(.bottom, 14)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(.system(size: 22, weight: .heavy))
                .foregroundStyle(Theme.primary)
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(Theme.sub)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 11)
        .background(Color(hex: "#f0f6f2"))
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    // MARK: 预算

    private func budget(_ screen: Screen) -> some View {
        Surface {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("每日时间预算")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.ink)
                    Spacer(minLength: 0)
                    Text("\(screen.minutes) 分钟")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                }
                Menu {
                    ForEach([10, 15, 20, 30, 40, 60], id: \.self) { minutes in
                        Button("\(minutes) 分钟") { store.setMinutes(minutes) }
                    }
                } label: {
                    HStack {
                        Text("\(screen.minutes) 分钟 ⌄")
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.ink)
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color(hex: "#d8e5dd"), lineWidth: 0.5)
                    )
                }
                .padding(.top, 8)
                Text("断更 ≥ 3 天自动暂停新卡；当天完成不补位。")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                    .padding(.top, 8)
            }
        }
        .padding(.bottom, 14)
    }

    // MARK: 备份

    private var backup: some View {
        Surface {
            VStack(alignment: .leading, spacing: 0) {
                Text("记录备份")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.ink)
                Text("导出当前学生记录；恢复前会检查格式与所属档案。")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                    .padding(.top, 3)

                HStack(spacing: 8) {
                    if let exportURL {
                        ShareLink(item: exportURL) {
                            Text("导出记录")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(Theme.soft)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    } else {
                        Button("导出记录") { prepareExport() }
                            .buttonStyle(LightButtonStyle(full: true))
                    }
                    Button("恢复记录") { importing = true }
                        .buttonStyle(LightButtonStyle(full: true))
                }
                .padding(.top, 10)

                if let importError {
                    Text(importError)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.red)
                        .padding(.top, 8)
                }
            }
        }
        .padding(.bottom, 14)
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            importError = nil
            switch result {
            case .failure(let error):
                importError = error.localizedDescription
            case .success(let url):
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                // 恢复会覆盖当前学生的记录，先读进内存再要确认，不直接落库。
                guard let data = try? Data(contentsOf: url) else {
                    importError = "读不到这个文件"
                    return
                }
                pendingArchive = data
                confirmingRestore = true
            }
        }
        .confirmationDialog("恢复记录会覆盖当前学生的全部学习记录",
                            isPresented: $confirmingRestore, titleVisibility: .visible) {
            Button("覆盖并恢复", role: .destructive) {
                guard let data = pendingArchive else { return }
                do { try store.importArchive(data) } catch { importError = error.localizedDescription }
                pendingArchive = nil
            }
            Button("取消", role: .cancel) { pendingArchive = nil }
        } message: {
            Text("覆盖后无法撤销。建议先「导出记录」留一份。")
        }
    }

    private func prepareExport() {
        guard let data = store.exportArchive() else { importError = "导出失败"; return }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Bella_Valen_Learning_Backup.json")
        do {
            try data.write(to: url, options: .atomic)
            exportURL = url
        } catch {
            importError = "写入失败：\(error.localizedDescription)"
        }
    }

    // MARK: 模型代理

    private var proxy: some View {
        Surface {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("模型代理")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.ink)
                    Spacer(minLength: 0)
                    Text("Hy4 · Key 存于 Keychain")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                }
                TextField("自有代理 HTTPS 地址", text: $base)
                    .font(.system(size: 14))
                    .urlInput()
                    .padding(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color(hex: "#d8e5dd"), lineWidth: 0.5)
                    )
                    .padding(.top, 8)
                    .onSubmit { store.setBase(base) }
                    .accessibilityLabel("模型代理地址")

                SecureField("访问令牌（仅存本机）", text: $token)
                    .font(.system(size: 14))
                    .padding(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color(hex: "#d8e5dd"), lineWidth: 0.5)
                    )
                    .padding(.top, 8)
                    .accessibilityLabel("访问令牌")

                HStack(spacing: 8) {
                    Button("保存") {
                        store.setBase(base)
                        CoachService.saveToken(token)
                        token = ""
                    }
                    .buttonStyle(PrimaryButtonStyle(full: true))
                    Text(CoachService.configured() ? "已配置" : "未配置")
                        .font(.system(size: 11))
                        .foregroundStyle(CoachService.configured() ? Theme.primary : Theme.sub)
                }
                .padding(.top, 10)
            }
        }
        .padding(.bottom, 14)
    }

    // MARK: 说明

    private var textbook: some View {
        Surface {
            VStack(alignment: .leading, spacing: 4) {
                Text("教材信息")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.ink)
                SubText("法语　En Avant · 613 词 / 简明法语 · 1,141 词")
                SubText("生物　七、八年级 · 67 知识点 / 9 公式")
                SubText("化学　八年级 · 35 知识点 / 21 公式")
            }
        }
        .padding(.bottom, 14)
    }

    private func version(_ screen: Screen) -> some View {
        Surface {
            VStack(alignment: .leading, spacing: 4) {
                Text("版本信息")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.ink)
                SubText("应用　\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "-") ("
                        + "\(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "-"))")
                SubText("题库　\(store.catalog.dataVersion) · 原生渲染，无内嵌网页")
            }
        }
        .padding(.bottom, 14)
    }
}

/// 让两个 ButtonStyle 可以放在同一个三元表达式里
struct AnyButtonStyle: ButtonStyle {
    private let make: (Configuration) -> AnyView

    init<S: ButtonStyle>(_ style: S) {
        make = { AnyView(style.makeBody(configuration: $0)) }
    }

    func makeBody(configuration: Configuration) -> some View {
        make(configuration)
    }
}

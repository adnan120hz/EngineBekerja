import SwiftUI
import UIKit

// WorkGlass UI — blue wave design. Presentation only:
// every action below calls the original flagflipper mechanism unchanged
// (AccessController.prepare, FlagStore.set/addCustomFlag/repairOwnership/refresh).

private enum WG {
  static let deep = Color(red: 0.043, green: 0.388, blue: 0.898)      // #0B63E5
  static let mid = Color(red: 0.180, green: 0.490, blue: 0.914)       // #2E7DE9
  static let sky = Color(red: 0.263, green: 0.537, blue: 0.910)       // #4389E8
  static let wave = Color(red: 0.431, green: 0.655, blue: 0.945)      // #6EA7F1
  static let waveSoft = Color(red: 0.561, green: 0.733, blue: 0.961)  // #8FBBF5
  static let tile = Color(red: 0.863, green: 0.914, blue: 0.996)      // #DCE9FE
  static let background = Color(red: 0.961, green: 0.969, blue: 0.984) // #F5F7FB
  static let ink = Color(red: 0.067, green: 0.067, blue: 0.067)
  static let secondary = Color(red: 0.420, green: 0.447, blue: 0.502)
  static let shadow = Color(red: 0.043, green: 0.227, blue: 0.478).opacity(0.10)
}

private struct WaveShape: Shape {
  var lift: CGFloat
  func path(in rect: CGRect) -> Path {
    var p = Path()
    p.move(to: CGPoint(x: rect.minX, y: rect.minY))
    p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
    p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - 34 + lift))
    p.addCurve(
      to: CGPoint(x: rect.minX, y: rect.maxY - 62 + lift),
      control1: CGPoint(x: rect.width * 0.72, y: rect.maxY + 18 + lift),
      control2: CGPoint(x: rect.width * 0.30, y: rect.maxY - 96 + lift))
    p.closeSubpath()
    return p
  }
}

private struct WaveHeader<Content: View>: View {
  var height: CGFloat = 196
  @ViewBuilder var content: Content
  var body: some View {
    ZStack(alignment: .topLeading) {
      WaveShape(lift: 26).fill(WG.waveSoft.opacity(0.55))
      WaveShape(lift: 8).fill(WG.wave.opacity(0.45))
      WaveShape(lift: -12)
        .fill(LinearGradient(colors: [WG.deep, WG.mid, WG.sky],
                             startPoint: .topLeading, endPoint: .bottomTrailing))
      content
        .padding(.horizontal, 22)
        .padding(.top, 58)
    }
    .frame(height: height)
    .frame(maxWidth: .infinity)
  }
}

private struct IconTile: View {
  var systemName: String
  var size: CGFloat = 56
  var body: some View {
    RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
      .fill(WG.tile)
      .frame(width: size, height: size)
      .overlay(
        Image(systemName: systemName)
          .font(.system(size: size * 0.42, weight: .semibold))
          .foregroundStyle(WG.deep))
  }
}

private struct DropSlashTile: View {
  var body: some View {
    RoundedRectangle(cornerRadius: 17, style: .continuous)
      .fill(WG.tile)
      .frame(width: 56, height: 56)
      .overlay(
        ZStack {
          Image(systemName: "drop")
            .font(.system(size: 27, weight: .semibold))
          Rectangle()
            .frame(width: 34, height: 3)
            .rotationEffect(.degrees(-42))
        }
        .foregroundStyle(WG.deep))
  }
}

private struct Card<Content: View>: View {
  @ViewBuilder var content: Content
  var body: some View {
    content
      .padding(18)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(Color.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
      .shadow(color: WG.shadow, radius: 14, x: 0, y: 6)
  }
}

private struct RowCard: View {
  var title: String
  var subtitle: String
  var systemName: String? = nil
  var dropSlash: Bool = false
  var body: some View {
    Card {
      HStack(spacing: 16) {
        if dropSlash { DropSlashTile() }
        else if let systemName { IconTile(systemName: systemName) }
        VStack(alignment: .leading, spacing: 4) {
          Text(title).font(.system(size: 19, weight: .semibold)).foregroundStyle(WG.ink)
          Text(subtitle).font(.system(size: 15)).foregroundStyle(WG.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        Spacer(minLength: 0)
        Image(systemName: "chevron.right")
          .font(.system(size: 15, weight: .semibold))
          .foregroundStyle(WG.secondary.opacity(0.7))
      }
    }
  }
}

private struct GridCard: View {
  var title: String
  var subtitle: String
  var systemName: String
  var body: some View {
    Card {
      VStack(alignment: .leading, spacing: 12) {
        IconTile(systemName: systemName)
        VStack(alignment: .leading, spacing: 3) {
          Text(title).font(.system(size: 18, weight: .semibold)).foregroundStyle(WG.ink)
          Text(subtitle).font(.system(size: 14)).foregroundStyle(WG.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
      }
    }
  }
}

struct FlagFlipperView: View {
  @ObservedObject private var access = AccessController.shared
  @StateObject private var store = FlagStore()
  @State private var tab = 0
  @State private var search = ""
  @State private var changedOnly = false
  @State private var showingAddFlag = false

  private var visible: [FlagRecord] {
    store.records.filter { record in
      (!changedOnly || record.override == .on || record.override == .off)
        && (search.isEmpty || record.key.domain.localizedCaseInsensitiveContains(search)
          || record.key.name.localizedCaseInsensitiveContains(search))
    }
  }

  private var solariumFlags: [FlagRecord] {
    store.records.filter { $0.key.name.localizedCaseInsensitiveContains("solarium") }
  }

  var body: some View {
    NavigationStack {
      ZStack(alignment: .bottom) {
        WG.background.ignoresSafeArea()
        ScrollView {
          VStack(spacing: 18) {
            header
            Group {
              if tab == 0 { homeContent }
              else if tab == 1 { libraryContent }
              else { settingsContent }
            }
            .padding(.horizontal, 20)
            Color.clear.frame(height: 96)
          }
        }
        .ignoresSafeArea(edges: .top)
        tabBar
      }
      .toolbar(.hidden, for: .navigationBar)
      .sheet(isPresented: $showingAddFlag) {
        AddCustomFlagView(store: store)
      }
      .onAppear { store.refresh() }
      .onChange(of: access.isReady) { _, ready in if ready { store.refresh() } }
    }
  }

  // MARK: Header

  private var header: some View {
    WaveHeader(height: tab == 0 ? 212 : 188) {
      HStack(alignment: .center, spacing: 16) {
        Image("WGLogo")
          .resizable()
          .frame(width: 66, height: 66)
          .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
          .shadow(color: WG.shadow, radius: 8, x: 0, y: 4)
        VStack(alignment: .leading, spacing: 3) {
          Text("WorkGlass")
            .font(.system(size: 31, weight: .bold))
            .foregroundStyle(.white)
          Text("iOS \(UIDevice.current.systemVersion) • \(DeviceGate.machine ?? UIDevice.current.model)")
            .font(.system(size: 15))
            .foregroundStyle(.white.opacity(0.88))
        }
        Spacer(minLength: 0)
        accessPill
      }
    }
  }

  @ViewBuilder
  private var accessPill: some View {
    if access.isReady {
      HStack(spacing: 7) {
        Image(systemName: "checkmark.circle.fill")
        Text("Access Ready").font(.system(size: 14, weight: .semibold))
      }
      .foregroundStyle(.white)
      .padding(.horizontal, 14).padding(.vertical, 9)
      .background(.white.opacity(0.22), in: Capsule())
      .overlay(Capsule().stroke(.white.opacity(0.45), lineWidth: 1))
    } else {
      Button {
        access.prepare()
      } label: {
        HStack(spacing: 7) {
          if access.isWorking { ProgressView().tint(.white) }
          else { Image(systemName: "key.fill") }
          Text(access.isWorking ? "Preparing" : "Prepare Access")
            .font(.system(size: 14, weight: .semibold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 14).padding(.vertical, 9)
        .background(.white.opacity(0.22), in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.45), lineWidth: 1))
      }
      .disabled(access.isWorking || !DeviceGate.isSupported)
    }
  }

  // MARK: Home

  private var homeContent: some View {
    VStack(spacing: 18) {
      NavigationLink {
        DisableLiquidGlassView(store: store, flags: solariumFlags)
      } label: {
        RowCard(title: "Disable Liquid Glass",
                subtitle: "Turn off the glass effect system-wide",
                dropSlash: true)
      }
      .buttonStyle(.plain)

      if !access.isReady {
        Card {
          VStack(alignment: .leading, spacing: 10) {
            Text("Prepare Access").font(.system(size: 18, weight: .semibold)).foregroundStyle(WG.ink)
            Text(access.message).font(.system(size: 14)).foregroundStyle(WG.secondary)
            if access.isWorking { ProgressView(value: access.progress).tint(WG.deep) }
            Button {
              access.prepare()
            } label: {
              Text("Prepare Access")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(WG.deep, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .disabled(access.isWorking || !DeviceGate.isSupported)
          }
        }
      }

      if store.needsOwnershipRepair {
        Card {
          VStack(alignment: .leading, spacing: 10) {
            Text("Repair Directory Ownership")
              .font(.system(size: 18, weight: .semibold)).foregroundStyle(WG.ink)
            Button {
              store.repairOwnership()
            } label: {
              Text("Repair")
                .font(.system(size: 16, weight: .semibold)).foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 13)
                .background(WG.deep, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .disabled(!access.isReady)
          }
        }
      }

      LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)],
                spacing: 16) {
        Button { tab = 1 } label: {
          GridCard(title: "Flags", subtitle: "\(store.records.count) feature flags",
                   systemName: "flag.fill")
        }
        .buttonStyle(.plain)
        Button { showingAddFlag = true } label: {
          GridCard(title: "Custom Flag", subtitle: "Add your own flag",
                   systemName: "plus.app.fill")
        }
        .buttonStyle(.plain)
        .disabled(!access.isReady || store.isBusy || store.needsOwnershipRepair)
        Button { store.refresh() } label: {
          GridCard(title: "Refresh", subtitle: "\(store.liveDomainCount) live domains",
                   systemName: "arrow.clockwise")
        }
        .buttonStyle(.plain)
        Button { tab = 2 } label: {
          GridCard(title: "Settings", subtitle: "Access & about",
                   systemName: "gearshape.fill")
        }
        .buttonStyle(.plain)
      }

      NavigationLink {
        CreditsView()
      } label: {
        RowCard(title: "License and Credits",
                subtitle: "Version info & acknowledgements",
                systemName: "doc.text.fill")
      }
      .buttonStyle(.plain)

      Text(store.message)
        .font(.system(size: 13)).foregroundStyle(WG.secondary)
        .multilineTextAlignment(.center)
      Text("WorkGlass 2.0")
        .font(.system(size: 13)).foregroundStyle(WG.secondary.opacity(0.8))
    }
  }

  // MARK: Library

  private var libraryContent: some View {
    VStack(spacing: 16) {
      HStack(spacing: 10) {
        Image(systemName: "magnifyingglass").foregroundStyle(WG.secondary)
        TextField("Flag or domain", text: $search)
          .autocorrectionDisabled()
          .textInputAutocapitalization(.never)
        if !search.isEmpty {
          Button { search = "" } label: {
            Image(systemName: "xmark.circle.fill").foregroundStyle(WG.secondary.opacity(0.6))
          }
        }
      }
      .padding(.horizontal, 16).padding(.vertical, 13)
      .background(Color.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
      .shadow(color: WG.shadow, radius: 10, x: 0, y: 4)

      Card {
        Toggle(isOn: $changedOnly) {
          Text("Show forced values only")
            .font(.system(size: 16, weight: .medium)).foregroundStyle(WG.ink)
        }
        .tint(WG.deep)
      }

      HStack {
        Text("Flags (\(visible.count))")
          .font(.system(size: 18, weight: .semibold)).foregroundStyle(WG.ink)
        Spacer()
        Button { store.refresh() } label: {
          Image(systemName: "arrow.clockwise").foregroundStyle(WG.deep)
        }
        Button { showingAddFlag = true } label: {
          Image(systemName: "plus.circle.fill").foregroundStyle(WG.deep)
        }
        .disabled(!access.isReady || store.isBusy || store.needsOwnershipRepair)
        .accessibilityLabel("Add custom flag")
      }
      .padding(.horizontal, 4)

      Text("System definitions: \(store.liveDomainCount) live domains. An unspecified default is not an effective-state reading.")
        .font(.system(size: 13)).foregroundStyle(WG.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)

      LazyVStack(spacing: 12) {
        ForEach(visible) { record in
          flagRow(record)
        }
      }
    }
  }

  private func flagRow(_ record: FlagRecord) -> some View {
    Card {
      HStack(alignment: .center, spacing: 14) {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
          .fill(WG.tile).frame(width: 46, height: 46)
          .overlay(
            Text(String(record.key.domain.prefix(1)).uppercased())
              .font(.system(size: 18, weight: .bold)).foregroundStyle(WG.deep))
        VStack(alignment: .leading, spacing: 3) {
          Text(record.key.name).font(.system(size: 16, weight: .semibold))
            .foregroundStyle(WG.ink).textSelection(.enabled)
          Text(record.key.domain).font(.system(size: 13))
            .foregroundStyle(WG.secondary).textSelection(.enabled)
          Text("\(record.override.label) · Definition: \(record.defaultLabel)")
            .font(.system(size: 12)).foregroundStyle(WG.secondary)
          if let phase = record.developmentPhase {
            Text("Phase: \(phase)").font(.system(size: 12)).foregroundStyle(WG.secondary.opacity(0.8))
          }
        }
        Spacer(minLength: 0)
        Menu {
          Button("Force On", systemImage: "checkmark.circle") {
            store.set(record.key, enabled: true)
          }
          Button("Force Off", systemImage: "xmark.circle") {
            store.set(record.key, enabled: false)
          }
          Button("Use Default", systemImage: "arrow.uturn.backward") {
            store.set(record.key, enabled: nil)
          }
        } label: {
          Image(systemName: record.override == .on ? "checkmark.circle.fill"
            : record.override == .off ? "xmark.circle.fill" : "ellipsis.circle")
            .font(.title3)
            .foregroundStyle(record.override == .inherited || record.override == .unread
              ? WG.secondary : WG.deep)
            .accessibilityLabel("Change \(record.key.domain) / \(record.key.name)")
        }
        .disabled(!access.isReady || store.isBusy || store.needsOwnershipRepair)
      }
    }
  }

  // MARK: Settings

  private var settingsContent: some View {
    VStack(spacing: 16) {
      Card {
        VStack(spacing: 0) {
          settingsRow(icon: "key.fill", title: "Prepare Access",
                      subtitle: access.isReady ? "Access Ready" : access.message) {
            access.prepare()
          }
          .disabled(access.isWorking || access.isReady || !DeviceGate.isSupported)
          divider
          settingsRow(icon: "paintpalette.fill", title: "Appearance", subtitle: "Light") {}
          divider
          settingsRow(icon: "globe", title: "Language", subtitle: "English") {}
        }
      }
      Card {
        VStack(spacing: 0) {
          NavigationLink { CreditsView() } label: {
            settingsLabel(icon: "doc.text.fill", title: "License and Credits",
                          subtitle: "Version info & acknowledgements")
          }
          .buttonStyle(.plain)
          divider
          NavigationLink { CreditsView() } label: {
            settingsLabel(icon: "info.circle.fill", title: "About WorkGlass",
                          subtitle: "Feature flags, made simple")
          }
          .buttonStyle(.plain)
          divider
          settingsRow(icon: "tag.fill", title: "Version", subtitle: "2.0") {}
        }
      }
      if store.needsOwnershipRepair {
        Card {
          VStack(alignment: .leading, spacing: 10) {
            Text("Repair Directory Ownership")
              .font(.system(size: 18, weight: .semibold)).foregroundStyle(WG.ink)
            Button { store.repairOwnership() } label: {
              Text("Repair").font(.system(size: 16, weight: .semibold)).foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 13)
                .background(WG.deep, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .disabled(!access.isReady)
          }
        }
      }
      Text(store.message)
        .font(.system(size: 13)).foregroundStyle(WG.secondary)
        .multilineTextAlignment(.center)
    }
  }

  private var divider: some View {
    Divider().padding(.leading, 70).padding(.vertical, 4)
  }

  private func settingsLabel(icon: String, title: String, subtitle: String) -> some View {
    HStack(spacing: 16) {
      IconTile(systemName: icon, size: 46)
      VStack(alignment: .leading, spacing: 3) {
        Text(title).font(.system(size: 17, weight: .semibold)).foregroundStyle(WG.ink)
        Text(subtitle).font(.system(size: 14)).foregroundStyle(WG.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }
      Spacer(minLength: 0)
      Image(systemName: "chevron.right")
        .font(.system(size: 14, weight: .semibold))
        .foregroundStyle(WG.secondary.opacity(0.7))
    }
    .padding(.vertical, 8)
    .contentShape(Rectangle())
  }

  private func settingsRow(icon: String, title: String, subtitle: String,
                           action: @escaping () -> Void) -> some View {
    Button(action: action) {
      settingsLabel(icon: icon, title: title, subtitle: subtitle)
    }
    .buttonStyle(.plain)
  }

  // MARK: Tab bar

  private var tabBar: some View {
    HStack {
      tabButton(0, "Home", "house.fill")
      tabButton(1, "Library", "books.vertical.fill")
      tabButton(2, "Settings", "gearshape.fill")
    }
    .padding(.horizontal, 26)
    .padding(.top, 12)
    .padding(.bottom, 26)
    .background(
      Color.white
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .shadow(color: WG.shadow, radius: 16, x: 0, y: -4)
        .ignoresSafeArea(edges: .bottom))
  }

  private func tabButton(_ index: Int, _ title: String, _ icon: String) -> some View {
    Button {
      withAnimation(.easeInOut(duration: 0.18)) { tab = index }
    } label: {
      VStack(spacing: 4) {
        Image(systemName: icon)
          .font(.system(size: 21, weight: .semibold))
          .frame(width: 58, height: 34)
          .background(tab == index ? WG.tile : Color.clear, in: Capsule())
        Text(title).font(.system(size: 13, weight: .medium))
      }
      .foregroundStyle(tab == index ? WG.deep : WG.secondary)
      .frame(maxWidth: .infinity)
    }
    .buttonStyle(.plain)
  }
}

// MARK: - Disable Liquid Glass

private struct DisableLiquidGlassView: View {
  @ObservedObject var store: FlagStore
  @ObservedObject private var access = AccessController.shared
  var flags: [FlagRecord]

  var body: some View {
    ZStack {
      WG.background.ignoresSafeArea()
      ScrollView {
        VStack(spacing: 16) {
          WaveHeader(height: 168) {
            HStack(spacing: 16) {
              DropSlashTile()
              VStack(alignment: .leading, spacing: 3) {
                Text("Disable Liquid Glass")
                  .font(.system(size: 25, weight: .bold)).foregroundStyle(.white)
                Text("Turn off the glass effect system-wide")
                  .font(.system(size: 14)).foregroundStyle(.white.opacity(0.88))
              }
              Spacer(minLength: 0)
            }
          }
          VStack(spacing: 12) {
            if flags.isEmpty {
              Card {
                Text("No Solarium flags in the current catalog. Prepare Access, then Refresh in Library.")
                  .font(.system(size: 15)).foregroundStyle(WG.secondary)
              }
            }
            ForEach(flags) { record in
              Card {
                HStack(spacing: 14) {
                  VStack(alignment: .leading, spacing: 3) {
                    Text(record.key.name).font(.system(size: 16, weight: .semibold))
                      .foregroundStyle(WG.ink)
                    Text(record.key.domain).font(.system(size: 13)).foregroundStyle(WG.secondary)
                    Text("\(record.override.label) · Definition: \(record.defaultLabel)")
                      .font(.system(size: 12)).foregroundStyle(WG.secondary)
                  }
                  Spacer(minLength: 0)
                  Menu {
                    Button("Force Off", systemImage: "xmark.circle") {
                      store.set(record.key, enabled: false)
                    }
                    Button("Force On", systemImage: "checkmark.circle") {
                      store.set(record.key, enabled: true)
                    }
                    Button("Use Default", systemImage: "arrow.uturn.backward") {
                      store.set(record.key, enabled: nil)
                    }
                  } label: {
                    Image(systemName: record.override == .off ? "xmark.circle.fill"
                      : record.override == .on ? "checkmark.circle.fill" : "ellipsis.circle")
                      .font(.title3).foregroundStyle(WG.deep)
                  }
                  .disabled(!access.isReady || store.isBusy || store.needsOwnershipRepair)
                }
              }
            }
            Text("Force Off each Solarium flag, then restart your iPhone. Use Default brings Liquid Glass back.")
              .font(.system(size: 13)).foregroundStyle(WG.secondary)
              .frame(maxWidth: .infinity, alignment: .leading)
            Text(store.message)
              .font(.system(size: 13)).foregroundStyle(WG.secondary)
          }
          .padding(.horizontal, 20)
          Color.clear.frame(height: 30)
        }
      }
      .ignoresSafeArea(edges: .top)
    }
    .navigationBarTitleDisplayMode(.inline)
  }
}

// MARK: - License and Credits

private struct CreditsView: View {
  var body: some View {
    ZStack {
      WG.background.ignoresSafeArea()
      ScrollView {
        VStack(spacing: 16) {
          WaveHeader(height: 168) {
            HStack(spacing: 16) {
              Image("WGLogo").resizable().frame(width: 58, height: 58)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
              VStack(alignment: .leading, spacing: 3) {
                Text("License and Credits")
                  .font(.system(size: 25, weight: .bold)).foregroundStyle(.white)
                Text("WorkGlass 2.0")
                  .font(.system(size: 14)).foregroundStyle(.white.opacity(0.88))
              }
              Spacer(minLength: 0)
            }
          }
          VStack(spacing: 12) {
            credit("Adnan", "WorkGlass")
            credit("RomashkaTea", "ios-flagflipper — original feature flag engine")
            credit("LSNguyen", "Informant, iPhone 17 crash report, and the WorkGlass name")
            credit("WintechYT", "iOS 15 Lock Screen tip")
            credit("Beta Testers",
                   "Dima, alfndv1, Ahmad Wira, Emir, ajim, Nasser, Vine, Leo alfndv1")
            Card {
              VStack(alignment: .leading, spacing: 8) {
                Text("License").font(.system(size: 18, weight: .semibold)).foregroundStyle(WG.ink)
                Text("WorkGlass is free software under the GNU Affero General Public License v3.0 (AGPL-3.0), the same license as ios-flagflipper by RomashkaTea. The full license text is in the LICENSE file of the source repository.")
                  .font(.system(size: 14)).foregroundStyle(WG.secondary)
                Link("github.com/RomashkaTea/ios-flagflipper",
                     destination: URL(string: "https://github.com/RomashkaTea/ios-flagflipper")!)
                  .font(.system(size: 14, weight: .medium)).foregroundStyle(WG.deep)
                Link("github.com/adnan120hz/EngineBekerja",
                     destination: URL(string: "https://github.com/adnan120hz/EngineBekerja")!)
                  .font(.system(size: 14, weight: .medium)).foregroundStyle(WG.deep)
              }
            }
          }
          .padding(.horizontal, 20)
          Color.clear.frame(height: 30)
        }
      }
      .ignoresSafeArea(edges: .top)
    }
    .navigationBarTitleDisplayMode(.inline)
  }

  private func credit(_ name: String, _ detail: String) -> some View {
    Card {
      HStack(spacing: 16) {
        IconTile(systemName: "person.fill", size: 46)
        VStack(alignment: .leading, spacing: 3) {
          Text(name).font(.system(size: 17, weight: .semibold)).foregroundStyle(WG.ink)
          Text(detail).font(.system(size: 14)).foregroundStyle(WG.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        Spacer(minLength: 0)
      }
    }
  }
}

// MARK: - Add Custom Flag (original logic, new UI)

private struct AddCustomFlagView: View {
  @Environment(\.dismiss) private var dismiss
  @ObservedObject var store: FlagStore
  @ObservedObject private var access = AccessController.shared
  @State private var domain = ""
  @State private var name = ""
  @State private var enabled = true
  @State private var errorText: String?

  private var trimmedDomain: String {
    domain.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private var trimmedName: String {
    name.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private var canAdd: Bool {
    access.isReady && !store.isBusy && !store.needsOwnershipRepair
      && !trimmedDomain.isEmpty && !trimmedName.isEmpty
  }

  var body: some View {
    NavigationStack {
      ZStack {
        WG.background.ignoresSafeArea()
        ScrollView {
          VStack(spacing: 16) {
            Card {
              VStack(alignment: .leading, spacing: 14) {
                Text("Custom Flag").font(.system(size: 18, weight: .semibold)).foregroundStyle(WG.ink)
                TextField("Domain (for example: Global)", text: $domain)
                  .textInputAutocapitalization(.never)
                  .autocorrectionDisabled()
                  .padding(13)
                  .background(WG.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                TextField("Flag name", text: $name)
                  .textInputAutocapitalization(.never)
                  .autocorrectionDisabled()
                  .padding(13)
                  .background(WG.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                Picker("Initial override", selection: $enabled) {
                  Text("Force On").tag(true)
                  Text("Force Off").tag(false)
                }
                .pickerStyle(.segmented)
              }
            }
            Card {
              VStack(alignment: .leading, spacing: 8) {
                Text("Writes an override entry to FeatureFlags/Domain/\(trimmedDomain.isEmpty ? "<domain>" : trimmedDomain).plist. The flag does not need an existing system definition.")
                  .font(.system(size: 13)).foregroundStyle(WG.secondary)
                if let errorText {
                  Text(errorText).font(.system(size: 13)).foregroundStyle(.red)
                }
              }
            }
          }
          .padding(20)
        }
      }
      .navigationTitle("Add Custom Flag")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel") { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
          Button("Add") {
            guard store.addCustomFlag(
              domain: trimmedDomain, name: trimmedName, enabled: enabled
            ) else {
              errorText = store.message
              return
            }
            dismiss()
          }
          .disabled(!canAdd)
        }
      }
    }
    .preferredColorScheme(.light)
  }
}

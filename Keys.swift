import AppKit
import Carbon.HIToolbox
import SwiftUI

enum Action:Int,Codable,CaseIterable {
    case region, display
    var title:String { self == .region ? "Selecionar área" : "Tela inteira" }
    var symbol:String { self == .region ? "viewfinder" : "display" }
}
struct BindingKey:Codable,Identifiable,Equatable {
    var id = UUID()
    let action:Action
    let code:UInt32
    let flags:UInt32
    let key:String
    var label:String {
        [(controlKey,"⌃"),(optionKey,"⌥"),(shiftKey,"⇧"),(cmdKey,"⌘")].map { flags & UInt32($0.0) != 0 ? $0.1 : "" }.joined()+key
    }
    static let defaults = [BindingKey(action:.region,code:UInt32(kVK_ANSI_4),flags:UInt32(controlKey|optionKey),key:"4")]
    static func read(_ event:NSEvent,action:Action) -> BindingKey? {
        let code = Int(event.keyCode)
        let f = event.modifierFlags
        var mask:UInt32 = 0
        for (flag,value) in [(NSEvent.ModifierFlags.command,cmdKey),(.option,optionKey),(.control,controlKey),(.shift,shiftKey)] where f.contains(flag) { mask |= UInt32(value) }
        let functions = [122,120,99,118,96,97,98,100,101,109,103,111,105,107,113,106,64,79,80,90]
        let names = [49:"Espaço",36:"↩",48:"⇥",51:"⌫",117:"⌦",123:"←",124:"→",125:"↓",126:"↑",115:"Home",119:"End",116:"Page Up",121:"Page Down",76:"Enter",53:"Esc",114:"Help"]
        var key:String
        if let i = functions.firstIndex(of:code) { key = "F\(i+1)" }
        else if let name = names[code] { key = name }
        else if let text = event.characters(byApplyingModifiers:[]), !text.isEmpty, !text.unicodeScalars.contains(where:{$0.value < 32 || $0.value >= 0xf700 && $0.value <= 0xf8ff}) {
            key = (f.contains(.numericPad) ? "Num " : "") + text.uppercased()
        } else { return nil }
        return BindingKey(action:action,code:UInt32(code),flags:mask,key:key)
    }
}

@MainActor final class Keys:ObservableObject {
    static let shared = Keys()
    @Published var list:[BindingKey]
    @Published var inactive = Set<UUID>()
    @Published var recording:Action?
    @Published var warning = ""
    var trigger: (Action)->Void = { _ in }
    private var refs = [UUID:EventHotKeyRef]()
    private var ids = [UInt32:UUID]()
    private var next:UInt32 = 0
    private var handler:EventHandlerRef?
    private let prefs: UserDefaults
    private let key = "globalKeys.v1"
    init(prefs:UserDefaults = .standard) {
        self.prefs = prefs
        list = prefs.data(forKey:key).flatMap { try? JSONDecoder().decode([BindingKey].self,from:$0) } ?? BindingKey.defaults
    }
    func start() {
        var spec = EventTypeSpec(eventClass:OSType(kEventClassKeyboard),eventKind:UInt32(kEventHotKeyPressed))
        let result = InstallEventHandler(GetApplicationEventTarget(),{ _,event,_ in
            guard let event else { return OSStatus(eventNotHandledErr) }
            var token = EventHotKeyID()
            let status = GetEventParameter(event,EventParamName(kEventParamDirectObject),EventParamType(typeEventHotKeyID),nil,MemoryLayout<EventHotKeyID>.size,nil,&token)
            guard status == noErr,token.signature == 0x52534341 else { return OSStatus(eventNotHandledErr) }
            let id = token.id
            Task { @MainActor in Keys.shared.fire(id) }
            return noErr
        },1,&spec,nil,&handler)
        if result != noErr { inactive = Set(list.map(\.id)); return }
        resume()
    }
    func suspend() {
        for ref in refs.values { UnregisterEventHotKey(ref) }
        refs.removeAll()
        ids.removeAll()
    }
    func resume() {
        var unavailable = Set<UUID>()
        for k in list where refs[k.id] == nil && !register(k) { unavailable.insert(k.id) }
        inactive = unavailable
    }
    func fire(_ id:UInt32) {
        guard let k = list.first(where:{$0.id == ids[id]}) else { return }
        if recording != nil { warning = "Esse atalho já está em uso em “\(k.action.title)”."; return }
        trigger(k.action)
    }
    private func register(_ k:BindingKey) -> Bool {
        next += 1
        var ref:EventHotKeyRef?
        let status = RegisterEventHotKey(k.code,k.flags,EventHotKeyID(signature:0x52534341,id:next),GetApplicationEventTarget(),0,&ref)
        guard status == noErr,let ref else { return false }
        ids[next] = k.id
        refs[k.id] = ref
        return true
    }
    func record(_ event:NSEvent) {
        guard !event.isARepeat,let action = recording else { return }
        if event.keyCode == 53 && event.modifierFlags.intersection([.command,.shift,.option,.control]).isEmpty { cancel(); return }
        guard let k = BindingKey.read(event,action:action) else { warning = "Tecla indisponível. Tente outra."; return }
        add(k)
    }
    func add(_ k:BindingKey) {
        if let conflict = list.first(where:{$0.code == k.code && $0.flags == k.flags}) {
            warning = "Já cadastrado em “\(conflict.action.title)”."
            return
        }
        guard register(k) else { warning = "O sistema não liberou essa tecla. Tente outro atalho."; return }
        list.append(k)
        persist()
        cancel()
    }
    func remove(_ k:BindingKey) {
        if let ref = refs.removeValue(forKey:k.id) { UnregisterEventHotKey(ref) }
        ids = ids.filter{$0.value != k.id}
        inactive.remove(k.id)
        list.removeAll{$0.id == k.id}
        persist()
    }
    func cancel() { recording = nil; warning = "" }
    func persist() { if let data = try? JSONEncoder().encode(list) { prefs.set(data,forKey:key) } }
    func active(_ a:Action) -> [BindingKey] { list.filter { $0.action == a && !inactive.contains($0.id) } }
}

final class ShortcutWindow:NSWindow {
    override func sendEvent(_ event:NSEvent) {
        if event.type == .keyDown, Keys.shared.recording != nil { Keys.shared.record(event); return }
        super.sendEvent(event)
    }
    override func resignKey() { Keys.shared.cancel(); super.resignKey() }
}
let sea = Color(nsColor:accent)
let night = Color(nsColor:navy)
struct KeySettings:View {
    @ObservedObject var keys:Keys
    var body:some View {
        VStack(alignment:.leading,spacing:14) {
            HStack {
                Image(systemName:"keyboard").font(.title).foregroundStyle(sea)
                Text("Atalhos de captura").font(.title2.bold())
                Spacer()
            }
            Text("Adicione quantos atalhos quiser para cada ação. Eles funcionam mesmo com outros apps em primeiro plano.").fixedSize(horizontal:false,vertical:true).foregroundStyle(.secondary)
            ScrollView {
                VStack(spacing:12) {
                    ForEach(Action.allCases,id:\.self) { action in
                        VStack(alignment:.leading,spacing:10) {
                            HStack {
                                Label(action.title,systemImage:action.symbol).font(.headline)
                                Spacer()
                                Button("Adicionar",systemImage:"plus") {
                                    keys.cancel(); keys.recording = action
                                }.disabled(keys.recording != nil)
                            }
                            ForEach(keys.list.filter{$0.action == action}) { key in
                                HStack {
                                    Text(key.label).font(.system(size:16,weight:.semibold,design:.rounded)).padding(.horizontal,12).padding(.vertical,5).background(.white.opacity(0.12),in:RoundedRectangle(cornerRadius:7))
                                    if keys.inactive.contains(key.id) { Text("Indisponível").foregroundStyle(.orange) }
                                    Spacer()
                                    Button { keys.remove(key) } label: { Image(systemName:"minus.circle") }.buttonStyle(.plain).help("Remover atalho").disabled(keys.recording != nil)
                                }
                            }
                            if keys.recording == action {
                                HStack {
                                    Text("Pressione uma tecla ou combinação…").foregroundStyle(sea)
                                    Spacer()
                                    Button("Cancelar") { keys.cancel() }
                                }
                                if !keys.warning.isEmpty { Text(keys.warning).foregroundStyle(.orange) }
                            } else if !keys.list.contains(where:{$0.action == action}) {
                                Text("Sem atalho").foregroundStyle(.secondary)
                            }
                        }.padding(16).background(.white.opacity(0.06),in:RoundedRectangle(cornerRadius:14))
                    }
                }
            }
            Text("Uma tecla sozinha fica reservada ao Risca em todos os apps. Prefira F6 ou uma combinação. Algumas teclas de função exigem Fn. Esc cancela a gravação.").font(.callout).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            HStack {
                if !keys.list.contains(where:{$0.flags == BindingKey.defaults[0].flags && $0.code == BindingKey.defaults[0].code}) {
                    Button("Adicionar padrão ⌃⌥4") {
                        keys.recording = .region; keys.add(BindingKey.defaults[0])
                    }.disabled(keys.recording != nil)
                }
                Spacer()
                Text("Salvo automaticamente").font(.caption).foregroundStyle(sea)
            }
        }.padding(22).frame(width:480,height:498).background(night).environment(\.colorScheme,.dark)
    }
}

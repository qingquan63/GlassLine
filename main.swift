import Cocoa
import ApplicationServices

func allowed(_ prompt: Bool = false) -> Bool {
    if #available(macOS 27.3, *) {
        let options: [String:Any] = [kAXTrustedCheckOptionTargetBundleIdentifier as String:"com.apple.Music",
                                     kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String:prompt]
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }
    return false
}
typealias Element = AXUIElement
func read(_ e: Element, _ key: String) -> CFTypeRef? {
    var v: CFTypeRef?
    return AXUIElementCopyAttributeValue(e, key as CFString, &v) == .success ? v : nil
}
func children(_ e: Element, _ key: String = "AXChildren") -> [Element] {
    guard let v = read(e,key) else { return [] }
    if CFGetTypeID(v) == AXUIElementGetTypeID() { return [v as! Element] }
    return v as? [Element] ?? []
}
func str(_ e: Element, _ key: String) -> String { read(e,key) as? String ?? "" }
func active(_ e: Element) -> Bool {
    (read(e,"AXSelected") as? NSNumber)?.boolValue == true || str(e,"AXSelected") == "1"
}
func locate(_ root: Element) -> Element? {
    var queue = [root], i = 0
    while i < min(queue.count,180) {
        let e = queue[i]
        i += 1
        let role = str(e,"AXRole")
        if ["AXTable","AXOutline","AXRow","AXButton","AXStaticText","AXWebArea","AXToolbar"].contains(role) { continue }
        let kids = children(e)
        if ["Lyrics","歌词","歌詞","歌詞表示","Paroles","Liedtext"].contains(str(e,"AXDescription")) ||
            ["Lyrics","歌词","歌詞"].contains(str(e,"AXTitle")) {
            if role == "AXScrollArea" { return e }
            if let area = kids.first(where:{ str($0,"AXRole") == "AXScrollArea" }) { return area }
        }
        queue.append(contentsOf:kids.prefix(45))
    }
    return nil
}
final class Reader {
    var previousSelection = [Element]()
    var previousLine:Element?
    var lastIndex = -1
    var area: Element?
    var pid: pid_t = 0
    var retry = Date.distantPast
    func poll() -> (String,String) {
        guard allowed() else { return ("","等待授权访问音乐") }
        guard let p = NSRunningApplication.runningApplications(withBundleIdentifier:"com.apple.Music").first else {
            area = nil
            return ("","请打开音乐")
        }
        if pid != p.processIdentifier { pid = p.processIdentifier; area = nil; retry = .distantPast }
        if area == nil && Date() >= retry {
            retry = Date().addingTimeInterval(1.5)
            let app = AXUIElementCreateApplication(pid)
            AXUIElementSetMessagingTimeout(app, 0.4)
            var seen = Set<Element>()
            for key in ["AXMainWindow","AXFocusedWindow","AXWindows","AXChildren"] {
                for window in children(app,key) where seen.insert(window).inserted {
                    area = locate(window)
                    if area != nil { break }
                }
                if area != nil { break }
            }
        }
        guard let a = area else { return ("","请打开音乐的歌词面板") }
        let rows = children(a)
        if rows.isEmpty { area = nil; return ("","等待歌词") }
        var selected = rows.filter(active)
        if selected.isEmpty {
            selected = children(a,"AXSelectedChildren")
        }
        if selected.isEmpty {
            selected = rows.flatMap { children($0).prefix(2) }.filter(active)
        }
        // Music can leave the opening row selected while a second row advances.
        let changes = selected.filter { !previousSelection.contains($0) }
        let choice = changes.last ?? previousLine.flatMap { selected.contains($0) ? $0 : nil } ?? selected.last
        previousSelection = selected
        previousLine = choice
        selected = choice.map {[$0]} ?? []
        if diagnostics,let row = selected.first,let index = rows.firstIndex(of:row), index != lastIndex {
            lastIndex = index; trace("official row=\(index)")
        }
        var result = [String]()
        for row in selected.prefix(1) {
            let direct = children(row)
            for b in [row] + direct + direct.flatMap({children($0)}) where ["AXButton","AXStaticText"].contains(str(b,"AXRole")) {
                for line in ["AXDescription","AXTitle","AXValue"].map({str(b,$0)}) where !line.isEmpty &&
                   !["Instrumental Break","间奏","間奏"].contains(line) && !result.contains(line) { result.append(line) }
            }
        }
        return (result.joined(separator:"\n"), result.isEmpty ? "等待当前行或间奏结束" : "正在跟随官方歌词")
    }
}
final class Overlay: NSObject, NSApplicationDelegate {
    let panel = NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    let styles = NSMenu(), sizes = NSMenu()
    let plate = Plate()
    var look = Look(rawValue:UserDefaults.standard.integer(forKey:"look")) ?? .snow
    var sizeIndex = min(3,max(0,UserDefaults.standard.object(forKey:"sizeIndex") as? Int ?? 1))
    let labels = (0..<3).map{ _ in NSTextField(wrappingLabelWithString:"") }
    var display = ["","",""]
    var task: Task<Void,Never>?
    var revision = 0
    let status = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
    let info = NSMenuItem(title:"正在连接音乐",action:nil,keyEquivalent:"")
    let reader = Reader()
    let mini = Mini()
    let hideItem = NSMenuItem(title:"自动隐藏迷你播放器",action:#selector(toggleMini),keyEquivalent:"")
    var stopSignal: DispatchSourceSignal?
    @objc func toggleMini(){
        mini.enabled.toggle()
        UserDefaults.standard.set(mini.enabled,forKey:"hideMini")
        hideItem.state = mini.enabled ? .on : .off
        if !mini.enabled { mini.restore() }
        mini.next = .distantPast
        mini.scan()
    }
    func applicationWillTerminate(_ n:Notification){mini.restore()}
    var busy = false
    var last = ""
    let gripWindow = NSPanel(contentRect:NSRect(x:0,y:0,width:66,height:28),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    var dragging = false
    var origin = CGPoint.zero
    var anchor = UserDefaults.standard.string(forKey:"centerPoint").map{NSPointFromString($0)}
    var above = false
    var target = UserDefaults.standard.string(forKey:"translationTarget") ?? "zh-Hans"
    let languages = NSMenu()
    let languageMenu = NSMenuItem(title:"翻译为",action:nil,keyEquivalent:"")
    func reflectTarget() {
        for item in languages.items {
            item.state = item.representedObject as? String == target ? .on : .off
        }
        languageMenu.title = "翻译为　" + (choices.first{$0.0 == target}?.1 ?? "简体中文")
    }
    @objc func choose(_ item:NSMenuItem) {
        guard let code = item.representedObject as? String else { return }
        target = code
        UserDefaults.standard.set(code,forKey:"translationTarget")
        reflectTarget()
        render(last)
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        panel.contentView?.addSubview(plate)
        for label in labels {
            label.alignment = .center
            label.isSelectable = false
            label.maximumNumberOfLines = 2
            label.drawsBackground = false
            panel.contentView?.addSubview(label)
        }
        DispatchQueue.global().async { _ = Phonetics.shared }
        configureGrip()
        status.button?.title = "♫ 词"
        let m = NSMenu()
        m.addItem(info)
        m.addItem(.separator())
        hideItem.target = self
        hideItem.toolTip = "将迷你播放器收至屏幕边角。点击音符按钮恢复原位。"
        mini.button.target = self; mini.button.action = #selector(toggleMini)
        hideItem.state = mini.enabled ? .on : .off
        m.addItem(hideItem)
        signal(SIGTERM,SIG_IGN)
        stopSignal = DispatchSource.makeSignalSource(signal:SIGTERM,queue:.main)
        stopSignal?.setEventHandler { NSApp.terminate(nil) }
        stopSignal?.resume()
        addStyles(m)
        for (id,name) in choices {
            if id == "off" { languages.addItem(.separator()) }
            let option = languages.addItem(withTitle:name, action:#selector(choose(_:)),keyEquivalent:"")
            option.representedObject = id
            option.target = self
        }
        languageMenu.submenu = languages
        m.addItem(languageMenu)
        reflectTarget()
        for (title, action) in [("移到顶部或底部",#selector(moveLine)),("请求访问音乐…",#selector(access)),("退出 GlassLine",#selector(quit))] {
            m.addItem(withTitle:title,action:action,keyEquivalent:"").target = self
        }
        status.menu = m
        if !allowed() {
            _ = allowed(true)
        }
        Timer.scheduledTimer(withTimeInterval:0.28,repeats:true) { [weak self] _ in self?.tick() }.fire()
    }
    @objc func quit(){ NSApp.terminate(nil) }
    @objc func access(){ _ = allowed(true) }
    @objc func moveLine(){ anchor = nil; UserDefaults.standard.removeObject(forKey:"centerPoint"); above.toggle(); redraw() }
    func tick(){
        guard !busy else { return }
        mini.scan()
        busy = true
        DispatchQueue.global(qos:.userInitiated).async { [self] in
            let (line,msg) = reader.poll()
            DispatchQueue.main.async { [self] in
                busy = false
                let msg = mini.enabled && !mini.status.isEmpty ? msg + " · " + mini.status : msg
                if info.title != msg {trace(msg)}
                if info.title != msg { info.title = msg; status.button?.toolTip = msg }
                if line != last {
                    last = line; render(line)
                    if diagnostics {trace("parked=\(mini.parked != nil) musicHidden=\(NSRunningApplication.runningApplications(withBundleIdentifier:"com.apple.Music").first?.isHidden == true) visible=\(panel.isVisible) matches=\(!line.isEmpty && line.components(separatedBy:.newlines).contains(labels[1].stringValue))")}
                }
            }
        }
    }
    func render(_ line:String) {
        task?.cancel()
        revision += 1
        let token = revision
        guard !line.isEmpty else { display = ["","",""]; redraw(); return }
        let c = Content(line)
        if c.lang.hasPrefix("zh") {
            display = ["",c.original,""]
            redraw()
            return
        }
        let destination = target
        display = [c.pronunciation,c.original,official(c,destination)]
        redraw()
        task = Task.detached(priority:.userInitiated) { [weak self] in
            let sound = Phonetics.shared.readout(c)
            guard !Task.isCancelled else { return }
            await self?.update(token,sound,nil)
            let zh = await Translator.shared.translate(c,destination)
            guard !Task.isCancelled else { return }
            await self?.update(token,sound,zh)
        }
    }
    @MainActor func update(_ token:Int,_ sound:String,_ zh:String?) {
        guard token == revision else { return }
        display[0] = sound
        if let zh = zh { display[2] = zh }
        redraw()
    }
    func redraw() {
        guard !dragging else {return}
        let preferred = anchor.flatMap { p in NSScreen.screens.first { $0.frame.contains(p) } }
        guard !display[1].isEmpty, let screen = preferred ?? NSScreen.screens.first else { panel.orderOut(nil); gripWindow.orderOut(nil); return }
        var used:CGFloat = 0
        let f = screen.visibleFrame, w = min(f.width * 0.90,1480)
        let scale:CGFloat = [0.82,1,1.22,1.48][sizeIndex]
        let pad:CGFloat = look.background == nil ? 10 : 14
        var y = pad
        for i in [2,1,0] {
            let label = labels[i], text = display[i]
            label.isHidden = text.isEmpty
            if text.isEmpty { label.stringValue = ""; continue }
            let line = look.line(text,i,scale,w-72)
            used = max(used,min(w-48,ceil(line.size().width)))
            label.attributedStringValue = line
            label.preferredMaxLayoutWidth = w-48
            let h = max(ceil(look.size(i)*scale*1.38),ceil(label.fittingSize.height)+3)
            label.frame = NSRect(x:24,y:y,width:w-48,height:h)
            y += h + 2
        }
        let h = y+pad-2
        panel.setFrame(position(f,w,h,used+12),display:true)
        plate.isHidden = look.background == nil
        plate.look = look
        plate.frame = NSRect(x:(w-used-48)/2,y:0,width:used+48,height:h)
        plate.needsDisplay = true
        placeGrip()
        panel.orderFrontRegardless()
    }
}
if CommandLine.arguments.contains("--test") {
    Task {
        for example in ["The sky is clear today.","今日はいい天気です。","안녕하세요","今天是星期一","這是測試","Test\n/tɛst/\n测试"] {
            let c = Content(example)
            print(c.lang,Phonetics.shared.readout(c),await Translator.shared.translate(c))
        }
        for text in ["今天很好。\njīn tiān hěn hǎo","今天天气很好。","今天的天氣很好。","這是測試\nThis is a test."] {
            let c = Content(text)
            precondition(c.original == String(text.split(separator:"\n")[0]))
            precondition(c.pronunciation.isEmpty && Phonetics.shared.readout(c).isEmpty)
            for (code,_) in choices {
                let out = await Translator.shared.translate(c,code)
                precondition(official(c,code).isEmpty && out.isEmpty)
            }
        }
        for text in ["The sky is clear today.","今日はいい天気です。","안녕하세요"] {
            let translated = await Translator.shared.translate(Content(text))
            precondition(han(translated) && !Phonetics.shared.readout(Content(text)).isEmpty)
        }
        for code in ["zh-Hant","ja","ko","off"] {
            let result = await Translator.shared.translate(Content("The sky is clear today."),code)
            print(code,result)
            precondition(result.isEmpty == (code == "off"))
        }
        print("All language checks passed")
        exit(0)
    }
    dispatchMain()
}
let app = NSApplication.shared
let delegate = Overlay()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()

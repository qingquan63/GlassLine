import Cocoa
import ApplicationServices
let diagnostics = CommandLine.arguments.contains("--check-sync")
func trace(_ value:String) {
    if diagnostics { print(Int(Date().timeIntervalSince1970),value); fflush(stdout) }
}
func miniRect(_ w:Element)->CGRect? {
    guard let p = read(w,"AXPosition"),let s = read(w,"AXSize"),
          CFGetTypeID(p)==AXValueGetTypeID(),CFGetTypeID(s)==AXValueGetTypeID() else{return nil}
    var point = CGPoint.zero, size = CGSize.zero
    guard AXValueGetValue(p as! AXValue,.cgPoint,&point),AXValueGetValue(s as! AXValue,.cgSize,&size) else{return nil}
    return CGRect(origin:point,size:size)
}
@discardableResult func moveMini(_ w:Element,_ position:CGPoint)->Bool {
    var p = position
    guard let v = AXValueCreate(.cgPoint,&p) else{return false}
    return AXUIElementSetAttributeValue(w,"AXPosition" as CFString,v) == .success
}
final class Mini {
    var window:Element?
    var next = Date.distantPast
    var status = ""
    var parked:CGPoint?
    var enabled = UserDefaults.standard.object(forKey:"hideMini") as? Bool ?? true
    let badge = NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    let button = NSButton()
    init(){
        badge.backgroundColor = NSColor(srgbRed:0.09,green:0.12,blue:0.18,alpha:0.98)
        badge.isOpaque = false
        badge.level = .floating
        badge.hidesOnDeactivate = false
        badge.hasShadow = false
        badge.collectionBehavior = [.moveToActiveSpace,.fullScreenAuxiliary,.ignoresCycle]
        button.image = NSImage(systemSymbolName:"music.note",accessibilityDescription:"恢复迷你播放器")
        button.contentTintColor = .white
        button.isBordered = false
        button.toolTip = "显示迷你播放器并暂停自动隐藏"
        badge.contentView = button
    }
    var desktop:[CGRect] {
        let top = NSScreen.screens.first?.frame.maxY ?? 0
        return NSScreen.screens.map { s in
            let f = s.frame
            return CGRect(x:f.minX,y:top-f.maxY,width:f.width,height:f.height)
        }
    }
    var original:CGPoint? {
        get { UserDefaults.standard.string(forKey:"miniOriginal").map{NSPointFromString($0)} }
        set { UserDefaults.standard.set(newValue.map{NSStringFromPoint($0)},forKey:"miniOriginal") }
    }
    func restore(){
        badge.orderOut(nil)
        parked = nil
        guard let window,let old = original else{return}
        let dest = desktop.contains(where:{$0.contains(old)}) ? old : CGPoint(x:50,y:80)
        if moveMini(window,dest) { original = nil; trace("restored") }
    }
    func isMini(_ w:Element)->Bool {
        let title = str(w,"AXTitle").lowercased().replacingOccurrences(of:" ",with:"")
        return ["miniplayer","迷你播放器","迷你播放機","ミニプレーヤー"].contains(title) && str(w,"AXRole") == "AXWindow"
    }
    func cover(_ f:CGRect)->Bool {
        let hits = desktop.map{$0.intersection(f)}.filter{!$0.isNull && !$0.isEmpty}

        if hits.isEmpty { badge.orderOut(nil);return true }
        guard hits.count == 1,let part = hits.first,part.width <= 85,part.height <= 140,let screen = NSScreen.screens.first else{return false}
        let rect = CGRect(x:part.minX,y:screen.frame.maxY-part.maxY,width:part.width,height:part.height)
        if badge.frame != rect {badge.setFrame(rect,display:true)}
        if !badge.isVisible {badge.orderFrontRegardless()}
        return true
    }
    func scan(){
        guard Date() >= next else{return}
        next = Date().addingTimeInterval(0.9)
        guard enabled,let p = NSRunningApplication.runningApplications(withBundleIdentifier:"com.apple.Music").first,allowed() else {badge.orderOut(nil);status="";return}
        if p.isHidden {badge.orderOut(nil);status="音乐已隐藏";return}
        let app = AXUIElementCreateApplication(p.processIdentifier)
        AXUIElementSetMessagingTimeout(app,0.25)
        let windows = children(app,"AXWindows") + children(app,"AXMainWindow") + children(app,"AXFocusedWindow")
        guard let w = windows.first(where:isMini),let frame = miniRect(w) else {
            badge.orderOut(nil);window = nil;parked = nil;status = "未找到迷你播放器";return
        }
        window = w
        if (read(w,"AXFullScreen") as? NSNumber)?.boolValue == true {badge.orderOut(nil);status = "全屏时暂停隐藏";return}
        let minimized = (read(w,"AXMinimized") as? NSNumber)?.boolValue == true
        if !minimized && parked == frame.origin && cover(frame) {return}
        if !minimized && locate(w) == nil {
            if original != nil {restore()}
            status = "请打开迷你播放器的歌词面板";return
        }
        if minimized {
            guard AXUIElementSetAttributeValue(w,"AXMinimized" as CFString,kCFBooleanFalse) == .success else {status = "请从 Dock 恢复迷你播放器";return}
        }
        if original == nil {original = frame.origin}
        guard let edge = desktop.max(by:{$0.maxX < $1.maxX}),let left = desktop.map({$0.minX}).min() else{return}
        moveMini(w,CGPoint(x:edge.maxX+48,y:frame.minY))
        Thread.sleep(forTimeInterval:0.12)
        moveMini(w,CGPoint(x:edge.maxX+48,y:edge.maxY+32))
        Thread.sleep(forTimeInterval:0.12)
        if let f = miniRect(w), !cover(f) {
            moveMini(w,CGPoint(x:left-frame.width-48,y:edge.maxY+32))
            Thread.sleep(forTimeInterval:0.12)
        }
        guard let final = miniRect(w),cover(final) else {
            restore();status = "系统限制窗口位置";next = Date().addingTimeInterval(30);return
        }
        parked = final.origin
        status = "迷你播放器已收起"
        trace("parked frame=\(final) badge=\(badge.frame) minimizedBefore=\(minimized)")
    }
}

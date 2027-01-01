import Cocoa

final class Grip:NSView {
    var begin: (() -> Void)?
    var shift: ((CGPoint) -> Void)?
    var end: (() -> Void)?
    var start = CGPoint.zero
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow:Bool { false }
    override func resetCursorRects(){ addCursorRect(bounds,cursor:.openHand) }
    override func draw(_ dirtyRect:NSRect){
        let bg = NSBezierPath(roundedRect:bounds.insetBy(dx:1,dy:1),xRadius:13,yRadius:13)
        NSColor.black.withAlphaComponent(0.68).setFill()
        bg.fill()
        NSColor.white.withAlphaComponent(0.5).setStroke()
        bg.stroke()
        NSColor.white.setFill()
        for x in stride(from:bounds.midX-12,through:bounds.midX+12,by:6) {
            for y in [bounds.midY-3,bounds.midY+3] {
                NSBezierPath(ovalIn:NSRect(x:x-1.5,y:y-1.5,width:3,height:3)).fill()
            }
        }
    }
    override func mouseDown(with event:NSEvent){
        start = NSEvent.mouseLocation
        NSCursor.closedHand.push()
        begin?()
    }
    override func mouseDragged(with event:NSEvent){
        let p = NSEvent.mouseLocation
        shift?(CGPoint(x:p.x-start.x,y:p.y-start.y))
    }
    override func mouseUp(with event:NSEvent){
        NSCursor.pop()
        end?()
    }
}
extension Overlay {
    func configureGrip(){
        gripWindow.isOpaque = false
        gripWindow.backgroundColor = .clear
        gripWindow.hasShadow = false
        gripWindow.level = .floating
        gripWindow.hidesOnDeactivate = false
        gripWindow.collectionBehavior = panel.collectionBehavior
        let grip = Grip(frame:NSRect(x:0,y:0,width:66,height:28))
        grip.toolTip = "三指拖移或按住拖动，松开后记住位置"
        gripWindow.contentView = grip
        grip.begin = { [weak self] in
            guard let self else {return}
            dragging = true
            origin = panel.frame.origin
        }
        grip.shift = { [weak self] delta in
            guard let self else {return}
            panel.setFrameOrigin(NSPoint(x:origin.x+delta.x,y:origin.y+delta.y))
            placeGrip()
        }
        grip.end = { [weak self] in
            guard let self else {return}
            dragging = false
            let f = panel.frame
            anchor = CGPoint(x:f.midX,y:f.midY)
            UserDefaults.standard.set(NSStringFromPoint(anchor!),forKey:"centerPoint")
            redraw()
        }
        Timer.scheduledTimer(withTimeInterval:0.08,repeats:true){[weak self] _ in self?.hover()}
        NotificationCenter.default.addObserver(self,selector:#selector(screensChanged),name:NSApplication.didChangeScreenParametersNotification,object:nil)
    }
    @objc func screensChanged(){ redraw() }
    func placeGrip(){
        let f = panel.frame
        gripWindow.setFrameOrigin(CGPoint(x:f.midX-33,y:f.maxY-5))
    }
    func hover(){
        guard !dragging else {return}
        let f = panel.frame
        let area = NSRect(x:f.midX-min(320,f.width/2),y:f.minY,width:min(640,f.width),height:f.height+32)
        if panel.isVisible && area.contains(NSEvent.mouseLocation) {
            placeGrip()
            if !gripWindow.isVisible { gripWindow.orderFrontRegardless() }
        } else if gripWindow.isVisible { gripWindow.orderOut(nil) }
    }
    func position(_ f:CGRect,_ w:CGFloat,_ h:CGFloat,_ used:CGFloat)->CGRect {
        let point = anchor ?? CGPoint(x:f.midX,y:above ? f.maxY-h/2-30 : f.minY+32+h/2)
        let r = min(w,used+42)/2
        let cx = max(f.minX+r,min(f.maxX-r,point.x))
        let cy = max(f.minY+h/2,min(f.maxY-h/2-26,point.y))
        return CGRect(x:cx-w/2,y:cy-h/2,width:w,height:h)
    }
}

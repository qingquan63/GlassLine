import Cocoa

func rgb(_ hex:Int,_ opacity:CGFloat = 1) -> NSColor {
    NSColor(srgbRed:CGFloat(hex >> 16)/255,green:CGFloat(hex >> 8 & 255)/255,blue:CGFloat(hex & 255)/255,alpha:opacity)
}
enum Look:Int,CaseIterable {
    case snow, night, paper, mint, sunset, classic
    var name:String { ["清透白","夜幕玻璃","暖纸宋体","薄荷青","落日粉","经典描边"][rawValue] }
    var background:NSColor? {
        switch self {
        case .night:return rgb(0x0C1526,0.76)
        case .paper:return rgb(0xFFF6E3,0.94)
        default:return nil
        }
    }
    var ink:[NSColor] {
        let values = [[0xE2E6EF,0xFFFFFF,0xF2F5FF],[0xBDCADF,0xFFFFFF,0xA9EADA],
                      [0x755D49,0x38271C,0x8B4726],[0xDDFFFD,0x9BFFE2,0xFFFFFF],
                      [0xFFE6D9,0xFFB6C8,0xFFE5AA],[0xE8E8E8,0xFFFFFF,0xFFE69C]]
        return values[rawValue].map{rgb($0)}
    }
    func size(_ row:Int)->CGFloat {
        let sizes:[[CGFloat]] = [[17,30,21],[17,29,20],[17,31,21],[18,32,21],[18,32,22],[21,33,24]]
        return sizes[rawValue][row]
    }
    func font(_ row:Int,_ size:CGFloat)->NSFont {
        let weight:NSFont.Weight = row == 1 ? (self == .classic || self == .mint ? .bold : .semibold) : (self == .classic ? .semibold : .medium)
        let plain = NSFont.systemFont(ofSize:size,weight:weight)
        if self == .paper && row != 0 {return NSFont(name:row == 1 ? "STSongti-SC-Bold" : "STSongti-SC-Regular",size:size) ?? plain}
        if self == .mint || self == .sunset, let d = plain.fontDescriptor.withDesign(.rounded) { return NSFont(descriptor:d,size:size) ?? plain }
        return plain
    }
    func line(_ text:String,_ row:Int,_ scale:CGFloat,_ limit:CGFloat)->NSAttributedString {
        let p = NSMutableParagraphStyle()
        p.alignment = .center
        p.lineBreakMode = .byWordWrapping
        let normal = size(row)*scale
        let initial = font(row,normal)
        let width = (text as NSString).size(withAttributes:[.font:initial]).width
        let finalSize = normal*max(0.73,min(1,limit/max(1,width)))
        var values:[NSAttributedString.Key:Any] = [.font:font(row,finalSize),.paragraphStyle:p,.foregroundColor:ink[row]]
        if background == nil {
            let shadow = NSShadow()
            shadow.shadowColor = rgb(0x030710,0.98)
            shadow.shadowOffset = NSSize(width:0,height:-2)
            shadow.shadowBlurRadius = self == .classic ? 4 : 3
            values[.shadow] = shadow
            values[.strokeColor] = rgb(0x080E18,self == .classic ? 0.87 : 0.56)
            values[.strokeWidth] = self == .classic ? -2.4 : -1.15
        }
        return NSAttributedString(string:text,attributes:values)
    }
    func plate(_ rect:NSRect){
        guard let bg = background else {return}
        let radius = min(21,rect.height/2)
        let path = NSBezierPath(roundedRect:rect.insetBy(dx:1,dy:1),xRadius:radius,yRadius:radius)
        bg.setFill();path.fill()
        NSColor.white.withAlphaComponent(0.25).setStroke();path.stroke()
    }
}
final class Plate:NSView {
    var look:Look = .snow
    override func draw(_ dirtyRect:NSRect){look.plate(bounds)}
}
extension Overlay {
    func addStyles(_ menu:NSMenu){
        for look in Look.allCases {
            let item = styles.addItem(withTitle:look.name,action:#selector(pick(_:)),keyEquivalent:"")
            item.target = self; item.tag = look.rawValue
        }
        for (i,title) in ["小","标准","大","特大"].enumerated(){
            let item = sizes.addItem(withTitle:title,action:#selector(resizeText(_:)),keyEquivalent:"")
            item.target = self; item.tag = i
        }
        for (name,choices) in [("歌词样式",styles),("字号",sizes)] {
            let item = NSMenuItem(title:name,action:nil,keyEquivalent:"")
            item.submenu = choices
            menu.addItem(item)
        }
        refreshStyle()
    }
    func refreshStyle(){
        for i in styles.items {i.state = i.tag == look.rawValue ? .on : .off}
        for i in sizes.items {i.state = i.tag == sizeIndex ? .on : .off}
        redraw()
    }
    @objc func pick(_ item:NSMenuItem){
        look = Look(rawValue:item.tag) ?? .snow
        UserDefaults.standard.set(look.rawValue,forKey:"look")
        refreshStyle()
    }
    @objc func resizeText(_ item:NSMenuItem){
        sizeIndex = item.tag
        UserDefaults.standard.set(sizeIndex,forKey:"sizeIndex")
        refreshStyle()
    }
}

import SwiftUI

let palette: [Color] = [
    Color(red:0.08,green:0.36,blue:0.83), Color(red:0.02,green:0.47,blue:0.42),
    Color(red:0.45,green:0.26,blue:0.78), Color(red:0.77,green:0.26,blue:0.10),
    Color(red:0.70,green:0.16,blue:0.39), Color(red:0.15,green:0.43,blue:0.55),
    Color(red:0.29,green:0.43,blue:0.13)
]

extension Workspace {
    func tint(_ language:String) -> Color {
        if language == "待确认" { return .gray }
        return palette[(languages.firstIndex(of:language) ?? 0) % palette.count]
    }
}

struct TagPosition {
    let box: CGRect
    let tag: CGRect?
    let caption: String

    static func layout(_ items:[Segment], size:CGSize) -> [TagPosition] {
        let boxes = items.map { item in
            let r = item.rect
            return CGRect(x:20 + r.minX*size.width, y:32 + r.minY*size.height,
                          width:r.width*size.width, height:r.height*size.height)
        }
        var occupied = boxes
        return items.indices.map { i in
            let b = boxes[i]
            let number = String(i+1)
            let full = number + "  " + items[i].language
            // Only place labels in free space. Dense rows can still be selected by their outline.
            for caption in [full, number] {
                let width = ceil((caption as NSString).size(withAttributes:[.font:NSFont.systemFont(ofSize:11,weight:.semibold)]).width)+14
                let x = min(max(b.minX-1,2),size.width+38-width)
                for point in [CGPoint(x:x,y:b.minY-25),CGPoint(x:x,y:b.maxY+4),
                              CGPoint(x:b.maxX+4,y:b.midY-10),CGPoint(x:b.minX-width-4,y:b.midY-10)] {
                    let label = CGRect(origin:point,size:CGSize(width:width,height:20))
                    if label.minX >= 0, label.maxX <= size.width+40, label.minY >= 0, label.maxY <= size.height+64,
                       !occupied.contains(where:{ $0.insetBy(dx:-2,dy:-2).intersects(label) }) {
                        occupied.append(label)
                        return TagPosition(box:b,tag:label,caption:caption)
                    }
                }
            }
            return TagPosition(box:b,tag:nil,caption:full)
        }
    }
}

struct Board: View {
    @ObservedObject var workspace: Workspace
    let image: CGImage
    @State private var zoom = 1.0
    @State private var marked = true

    var body: some View {
        VStack(spacing:0) {
            HStack(spacing:12) {
                Text("截图").font(.headline)
                Text(verbatim:"\(image.width) × \(image.height)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                Spacer()
                Button { marked.toggle() } label: {
                    Label(marked ? "隐藏标注" : "显示标注", systemImage:marked ? "eye" : "eye.slash")
                }.disabled(workspace.items.isEmpty)
                Divider().frame(height:14)
                Button { zoom = max(1,zoom/1.5) } label: { Image(systemName:"minus.magnifyingglass") }.disabled(zoom <= 1).help("缩小")
                Button(zoom == 1 ? "适应" : "\(Int(zoom*100))%") { zoom = 1 }
                    .font(.callout.monospacedDigit()).frame(width:42).help("适应窗口")
                Button { zoom *= 1.5 } label: { Image(systemName:"plus.magnifyingglass") }.disabled(zoom > 8).help("放大")
            }.buttonStyle(.plain).padding(.horizontal,20).frame(height:54)
            Divider()
            GeometryReader { geo in
                let scale = min((geo.size.width-40)/Double(image.width),(geo.size.height-64)/Double(image.height))*zoom
                let size = CGSize(width:Double(image.width)*scale,height:Double(image.height)*scale)
                ScrollViewReader { proxy in
                    ScrollView([.horizontal,.vertical]) {
                        ZStack(alignment:.topLeading) {
                            Image(decorative:image,scale:1).resizable()
                                .frame(width:size.width,height:size.height)
                                .shadow(color:.black.opacity(0.10),radius:9,y:3)
                                .offset(x:20,y:32)
                            if marked { overlay(size:size) }
                        }
                        .frame(width:size.width+40,height:size.height+64,alignment:.topLeading)
                        .frame(minWidth:geo.size.width,minHeight:geo.size.height)
                    }
                    .onChange(of:workspace.selected) { id in
                        marked = true
                        if let id {
                            DispatchQueue.main.async { withAnimation { proxy.scrollTo(id,anchor:.center) } }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private func overlay(size:CGSize) -> some View {
        let positions = TagPosition.layout(workspace.items,size:size)
        ForEach(Array(workspace.items.enumerated()),id:\.element.id) { i,item in
            let placement = positions[i]
            let b = placement.box
            let active = workspace.selected == item.id
            let tint = workspace.tint(item.language)
            RoundedRectangle(cornerRadius:4)
                .fill(tint.opacity(active ? 0.18 : 0.045))
                .overlay(RoundedRectangle(cornerRadius:4).stroke(tint, lineWidth:active ? 3 : 1.5))
                .frame(width:b.width+2,height:b.height+2)
                .contentShape(Rectangle())
                .onTapGesture { workspace.selected = item.id }
                .help("\(i+1) · \(item.language)  \(item.text)")
                .id(item.id)
                .position(x:b.midX,y:b.midY)
            if let tag = placement.tag {
                Text(placement.caption).font(.system(size:11,weight:.semibold)).foregroundStyle(.white)
                    .frame(width:tag.width,height:tag.height).background(tint,in:.rect(cornerRadius:6))
                    .shadow(color:.black.opacity(0.14),radius:2,y:1)
                    .onTapGesture { workspace.selected = item.id }
                    .position(x:tag.midX,y:tag.midY)
            }
        }
    }
}

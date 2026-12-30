import SwiftUI

struct MainView: View {
    @ObservedObject var workspace: Workspace

    var body: some View {
        ZStack {
            LinearGradient(colors:[.cyan.opacity(0.11),.clear,.indigo.opacity(0.10)],
                           startPoint:.topLeading,endPoint:.bottomTrailing)
            VStack(spacing:0) {
                HStack(spacing:9) {
                    Image(systemName:"text.viewfinder").foregroundStyle(.blue).font(.title2)
                    Text("语镜").font(.system(size:17,weight:.semibold))
                    if !workspace.shortcut {
                        Text("快捷键不可用，请点击按钮截图").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if workspace.image != nil { captureButton }
                }.padding(.leading,92).padding(.trailing,20).frame(height:64)
                if let image = workspace.image {
                    HStack(spacing:14) {
                        Board(workspace:workspace,image:image)
                            .id(ObjectIdentifier(image))
                            .background(.background.opacity(0.66),in:.rect(cornerRadius:20))
                        Sidebar(workspace:workspace)
                            .frame(width:300)
                            .frosted(20)
                    }.padding(.horizontal,16)
                } else {
                    welcome
                }
                HStack(spacing:6) {
                    switch workspace.mode {
                    case .ask: Label("首次框选后，请选择识别方式。确认前不会上传。",systemImage:"hand.raised")
                    case .local: Label("仅在本机识别 · 语种支持取决于系统版本",systemImage:"desktopcomputer")
                    case .cloud: Label("选区将发送至硅基流动 · DeepSeek-V4.1-Flash",systemImage:"cloud")
                    }
                    Spacer()
                    if workspace.mode != .ask {
                        Button("更改识别方式") { workspace.choose(.ask) }.disabled(workspace.working)
                    }
                }.font(.caption).foregroundStyle(.secondary).padding(.horizontal,24).frame(height:40)
            }
        }
        .ignoresSafeArea()
        .alert("允许语镜截取屏幕",isPresented:$workspace.permission) {
            Button("打开系统设置") {
                NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
            }
            Button("取消",role:.cancel) {}
        } message: {
            Text("请打开屏幕录制设置，允许语镜并按提示重新打开。如果开关被锁定，请联系公司 IT。")
        }
    }

    private var captureButton: some View {
        Button(action:workspace.capture) {
            HStack(spacing:9) {
                Image(systemName:"viewfinder")
                Text("框选截图").fontWeight(.semibold)
                if workspace.shortcut {
                    Text("⇧⌘X").font(.system(size:13,weight:.medium))
                        .padding(.horizontal,6).padding(.vertical,2).background(.white.opacity(0.18),in:.rect(cornerRadius:5))
                }
            }.padding(.horizontal,19).padding(.vertical,10)
                .foregroundStyle(.white)
                .background(LinearGradient(colors:[Color(red:0.07,green:0.43,blue:0.95),Color(red:0.08,green:0.33,blue:0.83)],
                                           startPoint:.top,endPoint:.bottom),in:.capsule)
                .overlay(Capsule().strokeBorder(.white.opacity(0.22)))
                .shadow(color:.blue.opacity(0.22),radius:8,y:3)
        }.buttonStyle(.plain)
    }

    private var welcome: some View {
        VStack(spacing:0) {
            Spacer()
            ZStack {
                Circle().fill(.cyan.opacity(0.23)).frame(width:205,height:205).blur(radius:48).offset(x:-55,y:-20)
                Circle().fill(.indigo.opacity(0.18)).frame(width:190,height:190).blur(radius:44).offset(x:60,y:20)
                Image(systemName:"viewfinder").font(.system(size:127,weight:.ultraLight)).foregroundStyle(.blue.opacity(0.75)).scaleEffect(x:1.32,y:1)
                Text("文").font(.system(size:34,weight:.medium)).frame(width:62,height:62)
                    .foregroundStyle(.blue).frosted(17)
                    .rotationEffect(.degrees(-10)).offset(x:-32,y:-13)
                Text("A").font(.system(size:33,weight:.semibold,design:.rounded)).frame(width:57,height:57)
                    .foregroundStyle(.white).frosted(16,tint:.indigo)
                    .rotationEffect(.degrees(9)).offset(x:32,y:15)
            }.frame(height:140).padding(.bottom,18)
            Text("识别截图中的语种").font(.system(size:29,weight:.semibold))
            Text("框选屏幕上的文字，查看每段原文和对应的语种。")
                .font(.system(size:15)).foregroundStyle(.secondary).padding(.top,10).padding(.bottom,26)
            captureButton
            if let error = workspace.error { Text(error).foregroundStyle(.red).padding(.top,12) }
            Spacer()
            Spacer().frame(height:22)
        }.frame(maxWidth:.infinity)
    }
}

struct Sidebar: View {
    @ObservedObject var workspace: Workspace
    @State private var copied: UUID?
    var body: some View {
        VStack(spacing:0) {
            HStack {
                Text("识别结果").font(.headline)
                Spacer()
                if !workspace.items.isEmpty {
                    let count = workspace.languages.filter { !["待确认","数字","符号","数字或符号"].contains($0) }.count
                    Text("\(count) 种语言  ·  \(workspace.items.count) 段").font(.callout).foregroundStyle(.secondary)
                }
            }.padding(.horizontal,18).frame(height:54)
            Divider()
            if workspace.fallback {
                Text("云端连接失败，本次改用本机识别。")
                    .font(.callout).padding(.top,12)
            }
            if workspace.mode == .ask {
                Spacer()
                VStack(spacing:14) {
                    Image(systemName:"hand.raised").font(.largeTitle).foregroundStyle(.blue)
                    Text("确认公司允许外发吗？").font(.title3.bold())
                    Text("启用云端后，这张及今后每次框选的截图都会发到硅基流动，由 DeepSeek 识别。请确认公司允许外发，且选区不含敏感信息。")
                        .fixedSize(horizontal:false,vertical:true).lineSpacing(3)
                    Button("确认允许，启用云端") { workspace.choose(.cloud) }
                        .buttonStyle(.borderedProminent).controlSize(.large)
                    Button("仅在本机识别") { workspace.choose(.local) }
                        .buttonStyle(.bordered).controlSize(.large)
                    Text("不确定时请选本机。可在窗口底部更改。")
                        .font(.caption).foregroundStyle(.secondary)
                }.padding(.horizontal,22)
                Spacer()
            } else if workspace.working {
                Spacer()
                ProgressView().controlSize(.small)
                Text("正在识别文字和语种…").foregroundStyle(.secondary).padding(.vertical,12)
                Button("取消",action:workspace.stop).buttonStyle(.bordered)
                if workspace.mode == .cloud && !workspace.fallback {
                    Button("切换到本机识别") { workspace.choose(.local) }.buttonStyle(.bordered)
                }
                Spacer()
            } else if workspace.items.isEmpty {
                Spacer()
                Image(systemName:workspace.error == nil ? "text.magnifyingglass" : "exclamationmark.triangle")
                    .font(.largeTitle).foregroundStyle(.secondary)
                Text(workspace.error ?? "暂无识别结果").multilineTextAlignment(.center).padding(16)
                Button("重新识别",action:workspace.analyze).buttonStyle(.bordered)
                Spacer()
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing:4) {
                            ForEach(Array(workspace.items.enumerated()),id:\.element.id) { index, item in
                                row(index,item).id(item.id)
                            }
                        }.padding(9)
                    }
                    .onChange(of:workspace.selected) { id in
                        if let id { withAnimation { proxy.scrollTo(id,anchor:.center) } }
                    }
                }
            }
        }
    }

    private func row(_ index:Int, _ item:Segment) -> some View {
        let tint = workspace.tint(item.language)
        let active = workspace.selected == item.id
        return VStack(alignment:.leading,spacing:7) {
            HStack {
                Text(String(index+1)).font(.system(size:11,weight:.semibold,design:.rounded))
                    .foregroundStyle(.white).frame(minWidth:21,minHeight:21).background(tint,in:.capsule)
                Text(item.language).font(.system(size:13,weight:.semibold))
                Spacer()
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(item.text,forType:.string)
                    copied = item.id
                    DispatchQueue.main.asyncAfter(deadline:.now()+1.2) { if copied == item.id { copied = nil } }
                } label: {
                    Image(systemName:copied == item.id ? "checkmark" : "doc.on.doc").foregroundStyle(.secondary)
                }.buttonStyle(.plain).help("拷贝原文")
            }
            Text(item.text).font(.system(size:15)).fixedSize(horizontal:false,vertical:true)
                .frame(maxWidth:.infinity,alignment:.leading)
        }
        .padding(11).background(tint.opacity(active ? 0.14 : 0.035),in:.rect(cornerRadius:12))
        .overlay(RoundedRectangle(cornerRadius:12).strokeBorder(active ? tint : .clear,lineWidth:1.5))
        .contentShape(Rectangle()).onTapGesture { workspace.selected = item.id }
    }
}


private extension View {
    @ViewBuilder func frosted(_ radius: CGFloat, tint: Color? = nil) -> some View {
        let shape = RoundedRectangle(cornerRadius:radius, style:.continuous)
        if #available(macOS 26.0, *) {
            glassEffect(.regular.tint(tint), in:shape)
        } else {
            background(tint ?? .clear, in:shape)
                .background(.regularMaterial, in:shape)
                .overlay(shape.strokeBorder(.white.opacity(0.25)))
        }
    }
}

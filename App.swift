import SwiftUI

@main
struct CatApp: App {
    @State private var text = ""
    var body: some Scene {
        WindowGroup {
            VStack(alignment: .leading, spacing: 16) {
                Text("开启方法").font(.title2.bold())
                Text("设置 → 通用 → 键盘 → 键盘 → 添加新键盘 → 小猫键盘")
                Text("然后在下面长按地球键切换过来试试：")
                TextField("在这里打字", text: $text).textFieldStyle(.roundedBorder)
                Spacer()
            }.padding()
        }
    }
}

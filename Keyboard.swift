import UIKit

class KeyboardViewController: UIInputViewController {
    private let rows = [["q","w","e","r","t","y","u","i","o","p"],
                        ["a","s","d","f","g","h","j","k","l"],
                        ["⇧","z","x","c","v","b","n","m","⌫"],
                        ["🌐","中","，","空格","换行"]]
    private var keys: [[UIButton]] = []
    private var shift = false
    private var chinese = true
    private var buffer = ""
    private var dict: [String: [String]] = [:]
    private var choices: [(word: String, length: Int)] = []
    private let perch: CGFloat = 96
    private let pinyin = UILabel()
    private let bar = UIScrollView()
    private let arms = [CAShapeLayer(), CAShapeLayer()]
    private let paws = [CAShapeLayer(), CAShapeLayer()]
    private let head = UIImageView()
    private var face: UIImage?
    private var repeatTimer: Timer?
    private let fur = UIColor(red: 0.18, green: 0.16, blue: 0.2, alpha: 1)

    private var headX: CGFloat { view.bounds.width - 62 }

    override func viewDidLoad() {
        super.viewDidLoad()
        let height = view.heightAnchor.constraint(equalToConstant: 316)
        height.priority = UILayoutPriority(999)
        height.isActive = true
        loadDictionary()
        pinyin.font = .systemFont(ofSize: 15)
        view.addSubview(pinyin)
        bar.showsHorizontalScrollIndicator = false
        view.addSubview(bar)
        for row in rows {
            keys.append(row.map { title in
                let b = UIButton(type: .custom)
                b.setTitle(title, for: .normal)
                b.setTitleColor(.label, for: .normal)
                b.titleLabel?.font = .systemFont(ofSize: 20)
                b.backgroundColor = .secondarySystemBackground
                b.layer.cornerRadius = 6
                if title == "🌐" {
                    b.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
                } else {
                    b.addTarget(self, action: #selector(press(_:)), for: .touchDown)
                }
                if title == "⌫" {
                    b.addTarget(self, action: #selector(startRepeat(_:)), for: .touchDown)
                    b.addTarget(self, action: #selector(stopRepeat), for: [.touchUpInside, .touchUpOutside, .touchCancel])
                }
                view.addSubview(b)
                return b
            })
        }
        for i in 0...1 {
            arms[i].strokeColor = fur.cgColor
            arms[i].fillColor = nil
            arms[i].lineWidth = 12
            arms[i].lineCap = .round
            view.layer.addSublayer(arms[i])
            paws[i].fillColor = UIColor.white.cgColor
            paws[i].path = UIBezierPath(ovalIn: CGRect(x: -7, y: -7, width: 14, height: 14)).cgPath
            view.layer.addSublayer(paws[i])
        }
        if let path = Bundle(for: Self.self).path(forResource: "face", ofType: "png") {
            face = UIImage(contentsOfFile: path)
            head.contentMode = .scaleAspectFill
            head.clipsToBounds = true
            head.layer.cornerRadius = 32
        }
        head.image = face ?? drawCat(look: .zero)
        view.addSubview(head)
    }

    private func loadDictionary() {
        guard let path = Bundle(for: Self.self).path(forResource: "dict", ofType: "txt"),
              let text = try? String(contentsOfFile: path, encoding: .utf8) else { return }
        for line in text.split(separator: "\n") {
            let parts = line.split(separator: " ").map(String.init)
            if parts.count > 1 { dict[parts[0]] = Array(parts.dropFirst()) }
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let width = view.bounds.width
        let rowHeight = (view.bounds.height - perch) / 4
        let unit = width / 10
        for (i, row) in keys.enumerated() {
            var widths = row.map { _ in unit }
            if i == 2 { widths[0] = unit * 1.5; widths[8] = unit * 1.5 }
            if i == 3 { widths = [1.3, 1.3, 1, 4.2, 2.2].map { $0 * unit } }
            var x = (width - widths.reduce(0, +)) / 2
            for (j, key) in row.enumerated() {
                key.frame = CGRect(x: x + 2.5, y: perch + CGFloat(i) * rowHeight + 4,
                                   width: widths[j] - 5, height: rowHeight - 8)
                x += widths[j]
            }
        }
        keys[3][0].isHidden = !needsInputModeSwitchKey
        pinyin.frame = CGRect(x: 10, y: 8, width: width - 130, height: 20)
        bar.frame = CGRect(x: 6, y: 36, width: width - 118, height: 40)
        head.frame = face == nil ? CGRect(x: headX - 42, y: 4, width: 84, height: 72)
                                 : CGRect(x: headX - 32, y: 12, width: 64, height: 64)
        for side in 0...1 { reach(side, to: rest(side)) }
    }

    private func rest(_ side: Int) -> CGPoint {
        CGPoint(x: headX + (side == 0 ? -22 : 22), y: perch)
    }

    private func reach(_ side: Int, to point: CGPoint) {
        let sign: CGFloat = side == 0 ? -1 : 1
        let start = CGPoint(x: headX + sign * 20, y: 66)
        let path = UIBezierPath()
        path.move(to: start)
        path.addQuadCurve(to: point, controlPoint: CGPoint(x: (start.x + point.x) / 2 + sign * 14,
                                                           y: (start.y + point.y) / 2))
        arms[side].path = path.cgPath
        paws[side].position = point
    }

    @objc private func press(_ key: UIButton) {
        let title = key.title(for: .normal) ?? ""
        switch title {
        case "⇧":
            shift.toggle()
        case "中", "英":
            commitRaw()
            chinese.toggle()
            key.setTitle(chinese ? "中" : "英", for: .normal)
        case "⌫":
            if buffer.isEmpty { textDocumentProxy.deleteBackward() } else { buffer.removeLast() }
        case "空格":
            if buffer.isEmpty { textDocumentProxy.insertText(" ") } else { choose(0) }
        case "换行":
            if buffer.isEmpty { textDocumentProxy.insertText("\n") } else { commitRaw() }
        case "，":
            if !buffer.isEmpty { choose(0); commitRaw() }
            textDocumentProxy.insertText(chinese ? "，" : ",")
        default:
            if chinese && !shift {
                buffer += title
            } else {
                commitRaw()
                textDocumentProxy.insertText(shift ? title.uppercased() : title)
                shift = false
            }
        }
        keys[2][0].backgroundColor = shift ? .systemPink : .secondarySystemBackground
        refresh()
        animate(key)
    }

    private func animate(_ key: UIButton) {
        let side = key.center.x < headX ? 0 : 1
        reach(side, to: key.center)
        if face == nil {
            head.image = drawCat(look: CGPoint(x: key.center.x < headX ? -3 : 3, y: 3))
        }
        if key !== keys[2][0] { key.backgroundColor = .systemPink }
        let paw = UILabel(frame: CGRect(x: 0, y: 0, width: 28, height: 28))
        paw.text = "🐾"
        paw.center = key.center
        view.addSubview(paw)
        UIView.animate(withDuration: 0.7, animations: { paw.alpha = 0 }) { _ in paw.removeFromSuperview() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
            guard let self else { return }
            if key !== self.keys[2][0] { key.backgroundColor = .secondarySystemBackground }
            self.reach(side, to: self.rest(side))
        }
    }

    private func commitRaw() {
        if !buffer.isEmpty { textDocumentProxy.insertText(buffer) }
        buffer = ""
        refresh()
    }

    private func choose(_ index: Int) {
        guard index < choices.count else { commitRaw(); return }
        textDocumentProxy.insertText(choices[index].word)
        buffer = String(buffer.dropFirst(choices[index].length))
        refresh()
    }

    private func refresh() {
        pinyin.text = buffer
        choices = []
        var length = buffer.count
        while length > 0 && choices.count < 40 {
            for word in dict[String(buffer.prefix(length))] ?? [] {
                choices.append((word, length))
            }
            length -= 1
        }
        bar.subviews.forEach { $0.removeFromSuperview() }
        var x: CGFloat = 0
        for (i, choice) in choices.prefix(40).enumerated() {
            let b = UIButton(type: .custom)
            b.setTitle(choice.word, for: .normal)
            b.setTitleColor(i == 0 ? .systemPink : .label, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 21)
            b.tag = i
            b.addTarget(self, action: #selector(pick(_:)), for: .touchUpInside)
            let w = CGFloat(choice.word.count) * 22 + 20
            b.frame = CGRect(x: x, y: 0, width: w, height: 40)
            bar.addSubview(b)
            x += w
        }
        bar.contentSize = CGSize(width: x, height: 40)
        bar.contentOffset = .zero
    }

    @objc private func pick(_ sender: UIButton) { choose(sender.tag) }

    @objc private func startRepeat(_ key: UIButton) {
        stopRepeat()
        repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in
            self?.repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { _ in
                guard let self else { return }
                if self.buffer.isEmpty {
                    self.textDocumentProxy.deleteBackward()
                } else {
                    self.buffer.removeLast()
                    self.refresh()
                }
            }
        }
    }

    @objc private func stopRepeat() { repeatTimer?.invalidate() }

    private func drawCat(look: CGPoint) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 84, height: 72)).image { context in
            context.cgContext.translateBy(x: 42, y: 44)
            func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ color: UIColor) {
                color.setFill()
                UIBezierPath(ovalIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2)).fill()
            }
            let shape = UIBezierPath()
            shape.move(to: CGPoint(x: -34, y: -8))
            shape.addLine(to: CGPoint(x: -30, y: -44))
            shape.addLine(to: CGPoint(x: -8, y: -29))
            shape.addQuadCurve(to: CGPoint(x: 8, y: -29), controlPoint: CGPoint(x: 0, y: -31))
            shape.addLine(to: CGPoint(x: 30, y: -44))
            shape.addLine(to: CGPoint(x: 34, y: -8))
            shape.addQuadCurve(to: CGPoint(x: 0, y: 27), controlPoint: CGPoint(x: 36, y: 26))
            shape.addQuadCurve(to: CGPoint(x: -34, y: -8), controlPoint: CGPoint(x: -36, y: 26))
            fur.setFill()
            shape.fill()
            for x: CGFloat in [-13, 13] {
                oval(x, -4, 8, 9, UIColor(red: 1, green: 0.85, blue: 0.35, alpha: 1))
                oval(x + look.x, -3 + look.y, 4, 4, .black)
            }
            oval(0, 11, 4, 2.5, UIColor(red: 0.95, green: 0.66, blue: 0.7, alpha: 1))
            let whiskers = UIBezierPath()
            for (a, b) in [(CGPoint(x: 18, y: 12), CGPoint(x: 41, y: 9)), (CGPoint(x: 18, y: 16), CGPoint(x: 40, y: 20))] {
                for sign: CGFloat in [-1, 1] {
                    whiskers.move(to: CGPoint(x: a.x * sign, y: a.y))
                    whiskers.addLine(to: CGPoint(x: b.x * sign, y: b.y))
                }
            }
            UIColor.gray.setStroke()
            whiskers.lineWidth = 1.2
            whiskers.stroke()
        }
    }
}

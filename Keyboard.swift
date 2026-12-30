import UIKit

class KeyboardViewController: UIInputViewController {
    private let rows = [["q","w","e","r","t","y","u","i","o","p"],
                        ["a","s","d","f","g","h","j","k","l"],
                        ["⇧","z","x","c","v","b","n","m","⌫"],
                        ["🌐","，","空格","换行"]]
    private var keys: [[UIButton]] = []
    private var shift = false
    private let perch: CGFloat = 80
    private let arms = [CAShapeLayer(), CAShapeLayer()]
    private let head = UIImageView()
    private var repeatTimer: Timer?

    override func viewDidLoad() {
        super.viewDidLoad()
        let height = view.heightAnchor.constraint(equalToConstant: 300)
        height.priority = UILayoutPriority(999)
        height.isActive = true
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
        for arm in arms {
            arm.strokeColor = UIColor(white: 0.16, alpha: 1).cgColor
            arm.fillColor = nil
            arm.lineWidth = 11
            arm.lineCap = .round
            view.layer.addSublayer(arm)
        }
        if let path = Bundle(for: Self.self).path(forResource: "face", ofType: "png") {
            head.image = UIImage(contentsOfFile: path)
            head.contentMode = .scaleAspectFill
            head.clipsToBounds = true
            head.layer.cornerRadius = 32
        } else {
            head.image = drawCat()
        }
        view.addSubview(head)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let width = view.bounds.width
        let rowHeight = (view.bounds.height - perch) / 4
        let unit = width / 10
        for (i, row) in keys.enumerated() {
            var widths = row.map { _ in unit }
            if i == 2 { widths[0] = unit * 1.5; widths[8] = unit * 1.5 }
            if i == 3 { widths = [1.5, 1, 5, 2.5].map { $0 * unit } }
            var x = (width - widths.reduce(0, +)) / 2
            for (j, key) in row.enumerated() {
                key.frame = CGRect(x: x + 2.5, y: perch + CGFloat(i) * rowHeight + 4,
                                   width: widths[j] - 5, height: rowHeight - 8)
                x += widths[j]
            }
        }
        keys[3][0].isHidden = !needsInputModeSwitchKey
        head.frame = CGRect(x: width / 2 - 32, y: 8, width: 64, height: 64)
        for side in 0...1 { reach(side, to: rest(side)) }
    }

    private func rest(_ side: Int) -> CGPoint {
        CGPoint(x: view.bounds.width / 2 + (side == 0 ? -22 : 22), y: perch + 4)
    }

    private func reach(_ side: Int, to point: CGPoint) {
        let start = CGPoint(x: view.bounds.width / 2 + (side == 0 ? -20 : 20), y: 58)
        let path = UIBezierPath()
        path.move(to: start)
        path.addLine(to: point)
        arms[side].path = path.cgPath
    }

    @objc private func startRepeat(_ key: UIButton) {
        stopRepeat()
        repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in
            self?.repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { _ in
                self?.textDocumentProxy.deleteBackward()
            }
        }
    }

    @objc private func stopRepeat() { repeatTimer?.invalidate() }

    private func stamp(at point: CGPoint) {
        let paw = UILabel(frame: CGRect(x: 0, y: 0, width: 28, height: 28))
        paw.text = "🐾"
        paw.center = point
        view.addSubview(paw)
        UIView.animate(withDuration: 0.7, animations: { paw.alpha = 0 }) { _ in paw.removeFromSuperview() }
    }

    private func drawCat() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 64, height: 64)).image { _ in
            func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: UIColor) {
                color.setFill()
                UIBezierPath(ovalIn: CGRect(x: x, y: y, width: w, height: h)).fill()
            }
            let fur = UIColor(white: 0.16, alpha: 1)
            let pink = UIColor(red: 1, green: 0.6, blue: 0.68, alpha: 1)
            for (points, color) in [([CGPoint(x: 6, y: 30), CGPoint(x: 9, y: 3), CGPoint(x: 28, y: 16)], fur),
                                    ([CGPoint(x: 58, y: 30), CGPoint(x: 55, y: 3), CGPoint(x: 36, y: 16)], fur),
                                    ([CGPoint(x: 11, y: 22), CGPoint(x: 12, y: 10), CGPoint(x: 22, y: 17)], pink),
                                    ([CGPoint(x: 53, y: 22), CGPoint(x: 52, y: 10), CGPoint(x: 42, y: 17)], pink)] {
                let ear = UIBezierPath()
                ear.move(to: points[0])
                ear.addLine(to: points[1])
                ear.addLine(to: points[2])
                ear.close()
                color.setFill()
                ear.fill()
            }
            oval(2, 12, 60, 50, fur)
            for x: CGFloat in [12, 36] {
                oval(x, 27, 16, 18, .white)
                oval(x + 3, 30, 11, 13, .black)
                oval(x + 4, 31, 5, 5, .white)
            }
            oval(6, 45, 11, 7, pink)
            oval(47, 45, 11, 7, pink)
            oval(29, 45, 6, 4, pink)
        }
    }

    @objc private func press(_ key: UIButton) {
        let title = key.title(for: .normal) ?? ""
        switch title {
        case "⇧": shift.toggle(); key.backgroundColor = shift ? .systemPink : .secondarySystemBackground
        case "⌫": textDocumentProxy.deleteBackward()
        case "空格": textDocumentProxy.insertText(" ")
        case "换行": textDocumentProxy.insertText("\n")
        default:
            textDocumentProxy.insertText(shift ? title.uppercased() : title)
            shift = false
            keys[2][0].backgroundColor = .secondarySystemBackground
        }
        let side = key.center.x < view.bounds.width / 2 ? 0 : 1
        reach(side, to: key.center)
        stamp(at: key.center)
        if title != "⇧" {
            key.backgroundColor = .systemPink
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
            guard let self else { return }
            if title != "⇧" { key.backgroundColor = .secondarySystemBackground }
            self.reach(side, to: self.rest(side))
        }
    }
}

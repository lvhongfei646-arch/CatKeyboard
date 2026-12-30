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
    private let cat = UILabel()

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
                view.addSubview(b)
                return b
            })
        }
        for arm in arms {
            arm.strokeColor = UIColor.darkGray.cgColor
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
            cat.text = "🐱"
            cat.font = .systemFont(ofSize: 52)
            cat.textAlignment = .center
            cat.frame = CGRect(x: 0, y: 0, width: 64, height: 64)
            head.addSubview(cat)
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

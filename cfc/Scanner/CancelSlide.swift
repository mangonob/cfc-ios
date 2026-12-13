import CoreGraphics

struct CancelSlide {
    static let diameter: CGFloat = 52

    enum Touch {
        case began(CGFloat), moved(CGFloat), ended(CGFloat), cancelled
    }

    struct Press {
        private var startX: CGFloat?
        private(set) var slide: CancelSlide?

        // 按下即显示零位滑块。只有同一次触摸正常结束时才可能确认。
        mutating func handle(_ touch: Touch, width: CGFloat) -> Bool {
            switch touch {
            case .began(let x):
                startX = x
                slide = CancelSlide(width: width, translation: 0)
            case .moved(let x):
                guard let startX else { return false }
                slide = CancelSlide(width: width, translation: x - startX)
            case .ended(let x):
                guard let startX else { return false }
                self = Press()
                return CancelSlide(width: width, translation: x - startX).isReady
            case .cancelled:
                self = Press()
            }
            return false
        }
    }

    let offset: CGFloat
    let isReady: Bool
    let labelInset: CGFloat

    init(width: CGFloat, translation: CGFloat) {
        let travel = max(0, width - Self.diameter)
        let confirmationStart = travel * 0.8
        offset = min(max(0, translation), travel)
        // 只看当前位置，反向拖出确认区仍可撤回。
        isReady = travel > 0 && offset >= confirmationStart
        // 滑到确认区边缘时，大字号文案和滑块之间仍留出 8 pt。
        labelInset = width - confirmationStart + 8
    }

    var hintOpacity: Double {
        // 滑块距提示区不足 10 pt 时逐渐隐去文字。
        let gap = labelInset - Self.diameter - offset
        return Double(min(1, max(0, gap / 10)))
    }
}

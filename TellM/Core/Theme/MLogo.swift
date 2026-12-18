import SwiftUI

/// M's wave logo, traced from the vector on tellm.co (viewBox 293 x 89).
struct MLogoShape: Shape {
    static let aspectRatio: CGFloat = 293 / 89

    func path(in rect: CGRect) -> Path {
        let scale = min(rect.width / 293, rect.height / 89)
        let xOffset = rect.minX + (rect.width - 293 * scale) / 2
        let yOffset = rect.minY + (rect.height - 89 * scale) / 2
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: xOffset + x * scale, y: yOffset + y * scale)
        }

        var path = Path()
        path.move(to: pt(215.93, 0))
        path.addCurve(to: pt(244.786, 14.2412), control1: pt(228.744, 0), control2: pt(238.021, 6.41096))
        path.addCurve(to: pt(260.37, 39.4648), control1: pt(251.229, 21.6987), control2: pt(256.165, 31.3494))
        path.addCurve(to: pt(273.129, 60.5273), control1: pt(264.886, 48.1812), control2: pt(268.67, 55.3613))
        path.addCurve(to: pt(285.69, 67.3203), control1: pt(277.266, 65.3209), control2: pt(281.07, 67.3203))
        path.addLine(to: pt(292.05, 67.3203))
        path.addLine(to: pt(292.05, 88.8203))
        path.addLine(to: pt(285.69, 88.8203))
        path.addCurve(to: pt(256.854, 74.5752), control1: pt(272.881, 88.8203), control2: pt(263.611, 82.4041))
        path.addCurve(to: pt(241.28, 49.3555), control1: pt(250.418, 67.1189), control2: pt(245.484, 57.4689))
        path.addCurve(to: pt(228.517, 28.2969), control1: pt(236.765, 40.6411), control2: pt(232.979, 33.4619))
        path.addCurve(to: pt(215.93, 21.5), control1: pt(224.376, 23.5046), control2: pt(220.565, 21.5))
        path.addCurve(to: pt(203.351, 28.2939), control1: pt(211.295, 21.5001), control2: pt(207.487, 23.5032))
        path.addCurve(to: pt(190.596, 49.3535), control1: pt(198.891, 33.4586), control2: pt(195.109, 40.6378))
        path.addCurve(to: pt(175.022, 74.5771), control1: pt(186.394, 57.4677), control2: pt(181.462, 67.1194))
        path.addCurve(to: pt(146.17, 88.8203), control1: pt(168.26, 82.4087), control2: pt(158.985, 88.8203))
        path.addCurve(to: pt(117.318, 74.5762), control1: pt(133.355, 88.8203), control2: pt(124.08, 82.4081))
        path.addCurve(to: pt(101.747, 49.3516), control1: pt(110.879, 67.1179), control2: pt(105.947, 57.4665))
        path.addCurve(to: pt(88.999, 28.291), control1: pt(97.2354, 40.635), control2: pt(93.4553, 33.4561))
        path.addCurve(to: pt(76.4404, 21.5), control1: pt(84.8652, 23.4997), control2: pt(81.0638, 21.5001))
        path.addCurve(to: pt(63.8672, 28.2959), control1: pt(71.8153, 21.5), control2: pt(68.0081, 23.5016))
        path.addCurve(to: pt(51.1006, 49.3574), control1: pt(59.4052, 33.462), control2: pt(55.618, 40.6424))
        path.addCurve(to: pt(35.5195, 74.5771), control1: pt(46.8946, 57.4718), control2: pt(41.9579, 67.1211))
        path.addCurve(to: pt(6.67969, 88.8203), control1: pt(28.7601, 82.405), control2: pt(19.4883, 88.8203))
        path.addLine(to: pt(0, 88.8203))
        path.addLine(to: pt(0, 67.3203))
        path.addLine(to: pt(6.67969, 67.3203))
        path.addCurve(to: pt(19.2471, 60.5254), control1: pt(11.3011, 67.3203), control2: pt(15.1068, 65.32))
        path.addCurve(to: pt(32.0127, 39.4629), control1: pt(23.7082, 55.359), control2: pt(27.4951, 48.1784))
        path.addCurve(to: pt(47.5957, 14.2422), control1: pt(36.219, 31.3481), control2: pt(41.1557, 21.6985))
        path.addCurve(to: pt(76.4404, 0), control1: pt(54.357, 6.41398), control2: pt(63.6306, 0))
        path.addCurve(to: pt(105.277, 14.2461), control1: pt(89.2515, 0.00014264), control2: pt(98.5211, 6.41533))
        path.addCurve(to: pt(120.841, 39.4688), control1: pt(111.711, 21.7036), control2: pt(116.641, 31.3553))
        path.addCurve(to: pt(133.592, 60.5264), control1: pt(125.352, 48.1837), control2: pt(129.133, 55.3622))
        path.addCurve(to: pt(146.17, 67.3203), control1: pt(137.728, 65.3167), control2: pt(141.535, 67.3203))
        path.addCurve(to: pt(158.749, 60.5254), control1: pt(150.805, 67.3203), control2: pt(154.612, 65.3163))
        path.addCurve(to: pt(171.504, 39.4668), control1: pt(163.208, 55.3607), control2: pt(166.991, 48.1824))
        path.addCurve(to: pt(187.078, 14.2432), control1: pt(175.706, 31.3525), control2: pt(180.639, 21.701))
        path.addCurve(to: pt(215.93, 0), control1: pt(193.84, 6.41171), control2: pt(203.115, 0.000101787))
        path.closeSubpath()
        return path
    }
}

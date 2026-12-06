extends RefCounted

const FAMILIES := ["灰色岩石甲","蓝色空军甲","陆军甲"]
const LEVELS := [
 ["低级盔","低级岩石甲","中级岩石甲","改进岩石甲","辐射合金甲","钢筋岩石甲","高级防弹岩石甲","融合合金盔甲"],
 ["空军初始甲","空军入门甲","空军低级防弹甲","空军中级防弹甲","空军高级防弹甲"],
 ["陆军初始甲","陆军入门甲","陆军低级防弹甲","陆军中级防弹甲","陆军高级防弹甲","陆军复合岩甲","陆军合金甲","陆军终极甲"]
]
const COLORS := [Color("9da0a6"), Color("4c82bb"), Color("7d8d62")]

static func price(family: int, step: int) -> int:
 return 80 + family*30 + step*60 + step*step*13

static func defense(family: int, step: int) -> float:
 return 65.0 + family*18 + step*27

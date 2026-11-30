/**
 * 工具定义模型 —— 分类 + 工具元数据。
 * 界面据此自动生成工具网格和通用工作区，新增工具只需在此登记 + 在 Engine 实现。
 */

/** 工具分类 */
export enum ToolCategory {
  Text,
  Encode,
  Convert,
  Generate,
  Dev
}

export function categoryName(cat: ToolCategory): string {
  switch (cat) {
    case ToolCategory.Text: return '文本处理';
    case ToolCategory.Encode: return '编码哈希';
    case ToolCategory.Convert: return '格式换算';
    case ToolCategory.Generate: return '随机生成';
    case ToolCategory.Dev: return '开发工具';
    default: return '其他';
  }
}

export function categoryIcon(cat: ToolCategory): string {
  switch (cat) {
    case ToolCategory.Text: return '文';
    case ToolCategory.Encode: return '码';
    case ToolCategory.Convert: return '换';
    case ToolCategory.Generate: return '生';
    case ToolCategory.Dev: return '工';
    default: return '·';
  }
}

/** 工具所需的附加输入控件 */
export interface ToolOption {
  label: string;       // 控件标签
  key: string;         // 唯一键（用于取值）
  kind: string;        // 'text' | 'number' | 'select' | 'toggle'
  defaultValue: string;
  choices: string[];   // select 的选项
  min: number;         // number 最小值
  max: number;         // number 最大值
}

/** 工具定义 */
export interface ToolDef {
  id: string;
  name: string;
  category: ToolCategory;
  desc: string;
  inputLabel: string;      // 输入框上方提示
  inputPlaceholder: string;
  // 执行方式标记（界面据此调用不同引擎函数）
  action: string;
  options: ToolOption[];
  // 是否需要输入文本（有些工具如"当前时间戳"不需要）
  needInput: boolean;
  // 输出区是否只读（几乎都是）
  outputLabel: string;
  // 多行输入？
  multiline: boolean;
}

/** 构造 ToolOption 的辅助函数 */
export function optText(label: string, key: string, def: string): ToolOption {
  return { label: label, key: key, kind: 'text', defaultValue: def, choices: [], min: 0, max: 0 };
}

export function optNumber(label: string, key: string, def: string, min: number, max: number): ToolOption {
  return { label: label, key: key, kind: 'number', defaultValue: def, choices: [], min: min, max: max };
}

export function optSelect(label: string, key: string, def: string, choices: string[]): ToolOption {
  return { label: label, key: key, kind: 'select', defaultValue: def, choices: choices, min: 0, max: 0 };
}

export function optToggle(label: string, key: string, def: string): ToolOption {
  return { label: label, key: key, kind: 'toggle', defaultValue: def, choices: [], min: 0, max: 0 };
}

/** 全部工具定义 */
export function allTools(): ToolDef[] {
  const list: ToolDef[] = [];

  // ============ 文本处理 ============
  list.push({
    id: 'case', name: '大小写转换', category: ToolCategory.Text,
    desc: '大写/小写/标题/驼峰/蛇形/短横线',
    inputLabel: '输入文本', inputPlaceholder: 'hello world 或 helloWorld',
    action: 'case', needInput: true, outputLabel: '转换结果', multiline: true,
    options: [optSelect('转换模式', 'mode', '标题大小写',
      ['全大写', '全小写', '标题大小写', '驼峰 camelCase', '帕斯卡 PascalCase', '蛇形 snake_case', '短横线 kebab-case'])]
  });
  list.push({
    id: 'width', name: '全角半角转换', category: ToolCategory.Text,
    desc: '全角 ↔ 半角，中英文标点互换',
    inputLabel: '输入文本', inputPlaceholder: 'ＡＢＣ１２３，你好！',
    action: 'width', needInput: true, outputLabel: '转换结果', multiline: true,
    options: [optSelect('转换方向', 'mode', '转半角', ['转半角', '转全角'])]
  });
  list.push({
    id: 'stats', name: '文本统计', category: ToolCategory.Text,
    desc: '字数/行数/字节数/中英文字数统计',
    inputLabel: '输入文本', inputPlaceholder: '粘贴任意文本…',
    action: 'stats', needInput: true, outputLabel: '统计结果', multiline: true, options: []
  });
  list.push({
    id: 'lines', name: '行处理', category: ToolCategory.Text,
    desc: '去重/排序/反转/去空行/加行号',
    inputLabel: '输入文本（每行一项）', inputPlaceholder: 'apple\nbanana\napple',
    action: 'lines', needInput: true, outputLabel: '处理结果', multiline: true,
    options: [optSelect('操作', 'op', '去重',
      ['去重', '升序排序', '降序排序', '反转顺序', '删除空行', '去除首尾空格', '添加行号', '移除行号'])]
  });
  list.push({
    id: 'whitespace', name: '空白处理', category: ToolCategory.Text,
    desc: '去空格/压缩空格/去空行/换行符转换',
    inputLabel: '输入文本', inputPlaceholder: '  a   b  \n\n  c  ',
    action: 'whitespace', needInput: true, outputLabel: '处理结果', multiline: true,
    options: [optSelect('操作', 'op', '去除首尾空白',
      ['去除首尾空白', '压缩连续空格', '删除所有空白', '删除空行', '转为 LF', '转为 CRLF'])]
  });
  list.push({
    id: 'reverse', name: '文本反转', category: ToolCategory.Text,
    desc: '逐字符反转（兼容 emoji）',
    inputLabel: '输入文本', inputPlaceholder: 'Hello 世界',
    action: 'reverse', needInput: true, outputLabel: '反转结果', multiline: true, options: []
  });
  list.push({
    id: 'replace', name: '查找替换', category: ToolCategory.Text,
    desc: '普通/正则替换，支持忽略大小写',
    inputLabel: '输入文本', inputPlaceholder: '要处理的文本…',
    action: 'replace', needInput: true, outputLabel: '替换结果', multiline: true,
    options: [
      optText('查找内容', 'from', ''),
      optText('替换为', 'to', ''),
      optToggle('正则表达式', 'regex', 'false'),
      optToggle('忽略大小写', 'ignorecase', 'false')
    ]
  });
  list.push({
    id: 'pad', name: '文本对齐填充', category: ToolCategory.Text,
    desc: '左/右/居中对齐，指定宽度和填充字符',
    inputLabel: '输入文本', inputPlaceholder: 'Hello',
    action: 'pad', needInput: true, outputLabel: '填充结果', multiline: false,
    options: [
      optNumber('目标宽度', 'width', '20', 1, 500),
      optText('填充字符', 'fill', ' '),
      optSelect('对齐方式', 'align', '居中', ['左对齐', '右对齐', '居中'])
    ]
  });
  list.push({
    id: 'splitlen', name: '按长度切分', category: ToolCategory.Text,
    desc: '按固定字符数分行',
    inputLabel: '输入文本', inputPlaceholder: '一段长文本…',
    action: 'splitlen', needInput: true, outputLabel: '切分结果', multiline: true,
    options: [optNumber('每行长度', 'len', '20', 1, 10000)]
  });
  list.push({
    id: 'repeat', name: '文本重复', category: ToolCategory.Text,
    desc: '把文本重复 N 次',
    inputLabel: '输入文本', inputPlaceholder: '要重复的内容',
    action: 'repeat', needInput: true, outputLabel: '重复结果', multiline: true,
    options: [optNumber('重复次数', 'times', '3', 1, 10000)]
  });
  list.push({
    id: 'rot13', name: 'ROT13', category: ToolCategory.Text,
    desc: '经典字母位移加密/解密',
    inputLabel: '输入文本', inputPlaceholder: 'Hello World',
    action: 'rot13', needInput: true, outputLabel: '结果', multiline: true, options: []
  });
  list.push({
    id: 'morse', name: '摩尔斯电码', category: ToolCategory.Text,
    desc: '文本 ↔ 摩尔斯电码互转',
    inputLabel: '输入内容', inputPlaceholder: 'SOS 或 ... --- ...',
    action: 'morse', needInput: true, outputLabel: '结果', multiline: true,
    options: [optSelect('模式', 'mode', '文本转电码', ['文本转电码', '电码转文本'])]
  });
  list.push({
    id: 'wordfreq', name: '词频统计', category: ToolCategory.Text,
    desc: '统计词/行出现次数，降序排列',
    inputLabel: '输入文本', inputPlaceholder: 'apple banana apple…',
    action: 'wordfreq', needInput: true, outputLabel: '词频结果', multiline: true,
    options: [optToggle('按行统计', 'byline', 'false')]
  });

  // ============ 编码哈希 ============
  list.push({
    id: 'base64', name: 'Base64 编解码', category: ToolCategory.Encode,
    desc: '文本 ↔ Base64 互转',
    inputLabel: '输入文本', inputPlaceholder: '任意文本或 Base64 串',
    action: 'base64', needInput: true, outputLabel: '结果', multiline: true,
    options: [optSelect('模式', 'mode', '编码', ['编码', '解码'])]
  });
  list.push({
    id: 'urlcode', name: 'URL 编解码', category: ToolCategory.Encode,
    desc: 'URL 百分号编码/解码',
    inputLabel: '输入文本', inputPlaceholder: 'https:// example.com/?q=你好',
    action: 'urlcode', needInput: true, outputLabel: '结果', multiline: true,
    options: [optSelect('模式', 'mode', '编码', ['编码', '解码'])]
  });
  list.push({
    id: 'htmlcode', name: 'HTML 实体编解码', category: ToolCategory.Encode,
    desc: '< > & " 等实体转义',
    inputLabel: '输入文本', inputPlaceholder: '<div class="x">',
    action: 'htmlcode', needInput: true, outputLabel: '结果', multiline: true,
    options: [optSelect('模式', 'mode', '转义', ['转义', '反转义'])]
  });
  list.push({
    id: 'unicode', name: 'Unicode 转义', category: ToolCategory.Encode,
    desc: '\\uXXXX 编码与解码',
    inputLabel: '输入文本', inputPlaceholder: '你好 或 \\u4f60\\u597d',
    action: 'unicode', needInput: true, outputLabel: '结果', multiline: true,
    options: [optSelect('模式', 'mode', '转义', ['转义', '反转义'])]
  });
  list.push({
    id: 'hash', name: '哈希计算', category: ToolCategory.Encode,
    desc: 'MD5 / SHA-256 / SHA-512',
    inputLabel: '输入文本', inputPlaceholder: '要计算哈希的文本',
    action: 'hash', needInput: true, outputLabel: '哈希值', multiline: true,
    options: [optSelect('算法', 'algo', 'SHA-256', ['MD5', 'SHA-256', 'SHA-512'])]
  });

  // ============ 格式换算 ============
  list.push({
    id: 'base-convert', name: '进制转换', category: ToolCategory.Convert,
    desc: '二进制/八进制/十进制/十六进制互转',
    inputLabel: '输入数字', inputPlaceholder: '255 或 FF 或 11111111',
    action: 'baseconvert', needInput: true, outputLabel: '转换结果', multiline: false,
    options: [
      optSelect('来源进制', 'from', '十进制', ['二进制', '八进制', '十进制', '十六进制']),
      optSelect('目标进制', 'to', '十六进制', ['二进制', '八进制', '十进制', '十六进制'])
    ]
  });
  list.push({
    id: 'unit', name: '单位换算', category: ToolCategory.Convert,
    desc: '长度/重量/温度/面积/体积/时间/数据/速度',
    inputLabel: '输入数值', inputPlaceholder: '例如 100',
    action: 'unit', needInput: true, outputLabel: '换算结果', multiline: false,
    options: [
      optSelect('类别', 'kind', '长度', ['长度', '重量', '温度', '面积', '体积', '时间', '数据', '速度']),
      optText('从单位', 'from', '千米'),
      optText('到单位', 'to', '米')
    ]
  });
  list.push({
    id: 'timestamp', name: '时间戳转换', category: ToolCategory.Convert,
    desc: '时间戳 ↔ 日期，自动识别秒/毫秒',
    inputLabel: '输入时间戳或日期', inputPlaceholder: '1737012345 或 2026-11-24 21:00:00',
    action: 'timestamp', needInput: true, outputLabel: '转换结果', multiline: true,
    options: [optSelect('模式', 'mode', '时间戳转日期', ['时间戳转日期', '日期转时间戳'])]
  });
  list.push({
    id: 'nowts', name: '当前时间戳', category: ToolCategory.Convert,
    desc: '获取此刻的时间戳（秒/毫秒）',
    inputLabel: '', inputPlaceholder: '',
    action: 'nowts', needInput: false, outputLabel: '当前时间', multiline: true, options: []
  });
  list.push({
    id: 'datediff', name: '日期差值', category: ToolCategory.Convert,
    desc: '计算两个日期相差天数/小时',
    inputLabel: '输入两个日期', inputPlaceholder: '2026-01-01, 2026-11-24',
    action: 'datediff', needInput: true, outputLabel: '差值结果', multiline: true, options: []
  });
  list.push({
    id: 'color', name: '颜色转换', category: ToolCategory.Convert,
    desc: 'HEX ↔ RGB ↔ HSL，含反向色',
    inputLabel: '输入颜色', inputPlaceholder: '#FF5722 或 255,87,34',
    action: 'color', needInput: true, outputLabel: '颜色信息', multiline: true, options: []
  });
  list.push({
    id: 'calculator', name: '科学计算器', category: ToolCategory.Convert,
    desc: '四则运算 + 括号 + 幂（安全解析）',
    inputLabel: '输入表达式', inputPlaceholder: '(1+2)*3^2-5',
    action: 'calculator', needInput: true, outputLabel: '计算结果', multiline: false, options: []
  });
  list.push({
    id: 'chinese-amount', name: '数字转中文金额', category: ToolCategory.Convert,
    desc: '1234.56 → 壹仟贰佰叁拾肆元伍角陆分',
    inputLabel: '输入金额', inputPlaceholder: '1234.56',
    action: 'chineseamount', needInput: true, outputLabel: '中文大写', multiline: false, options: []
  });

  // ============ 随机生成 ============
  list.push({
    id: 'uuid', name: 'UUID 生成', category: ToolCategory.Generate,
    desc: '批量生成 UUID v4',
    inputLabel: '', inputPlaceholder: '',
    action: 'uuid', needInput: false, outputLabel: 'UUID 列表', multiline: true,
    options: [optNumber('生成数量', 'count', '5', 1, 100)]
  });
  list.push({
    id: 'password', name: '强密码生成', category: ToolCategory.Generate,
    desc: '安全随机，可选字符集',
    inputLabel: '', inputPlaceholder: '',
    action: 'password', needInput: false, outputLabel: '生成的密码', multiline: true,
    options: [
      optNumber('密码长度', 'len', '16', 4, 128),
      optNumber('生成数量', 'count', '3', 1, 50),
      optToggle('小写字母', 'lower', 'true'),
      optToggle('大写字母', 'upper', 'true'),
      optToggle('数字', 'digit', 'true'),
      optToggle('特殊符号', 'symbol', 'true')
    ]
  });
  list.push({
    id: 'pwdcheck', name: '密码强度检测', category: ToolCategory.Generate,
    desc: '评估密码强度和字符构成',
    inputLabel: '输入密码', inputPlaceholder: '输入要检测的密码',
    action: 'pwdcheck', needInput: true, outputLabel: '强度分析', multiline: true, options: []
  });
  list.push({
    id: 'randomnum', name: '随机数生成', category: ToolCategory.Generate,
    desc: '指定范围的随机整数/小数',
    inputLabel: '', inputPlaceholder: '',
    action: 'randomnum', needInput: false, outputLabel: '随机数', multiline: true,
    options: [
      optNumber('最小值', 'min', '1', -1000000000, 1000000000),
      optNumber('最大值', 'max', '100', -1000000000, 1000000000),
      optNumber('生成数量', 'count', '10', 1, 1000),
      optNumber('小数位数(0为整数)', 'decimals', '0', 0, 10)
    ]
  });
  list.push({
    id: 'randomhex', name: '随机字符串', category: ToolCategory.Generate,
    desc: '生成随机十六进制串（令牌/盐值）',
    inputLabel: '', inputPlaceholder: '',
    action: 'randomhex', needInput: false, outputLabel: '随机字符串', multiline: true,
    options: [optNumber('长度', 'len', '32', 1, 4096)]
  });

  // ============ 开发工具 ============
  list.push({
    id: 'json', name: 'JSON 格式化', category: ToolCategory.Dev,
    desc: '格式化/压缩/校验 JSON',
    inputLabel: '输入 JSON', inputPlaceholder: '{"name":"test","value":123}',
    action: 'json', needInput: true, outputLabel: '结果', multiline: true,
    options: [
      optSelect('操作', 'op', '格式化', ['格式化', '压缩', '校验']),
      optNumber('缩进空格', 'indent', '2', 0, 8)
    ]
  });

  return list;
}

/** 按分类取工具 */
export function toolsByCategory(cat: ToolCategory): ToolDef[] {
  return allTools().filter((t: ToolDef) => t.category === cat);
}

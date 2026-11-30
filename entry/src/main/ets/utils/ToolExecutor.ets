/**
 * 工具执行器 —— 把界面上的 action 分派到各工具函数。
 * options 是一个 Map，键为 ToolOption.key，值为界面上的当前值（字符串）。
 * 所有工具返回单个字符串，直接展示在输出区。
 */

import { ToolDef } from '../model/ToolDefs';
import {
  CaseMode, convertCase, convertWidth, textStats, splitLines,
  LineOp, processLines, WhiteOp, processWhitespace, reverseText,
  findReplace, AlignMode, padText,
  base64Encode, base64Decode, urlEncode, urlDecode, htmlEncode, htmlDecode,
  unicodeEscape, unicodeUnescape, JsonOp, jsonTool, hashText,
  MorseMode, morseTool, rot13, repeatTimes, splitByLength
} from './TextTools';
import {
  convertBase, convertUnit, UnitKind, formatNum,
  TimeMode, timeTool, nowTimestamp, dateDiff,
  generateUuid, generatePassword, checkPasswordStrength,
  colorTool, calculator, numberToChinese, randomNumber, wordFrequency, randomHex
} from './NumberTools';

/** 从 options 里安全取整数 */
function optInt(options: Map<string, string>, key: string, def: number): number {
  const v: string | undefined = options.get(key);
  if (v === undefined) {
    return def;
  }
  const n: number = parseInt(v);
  return Number.isNaN(n) ? def : n;
}

/** 从 options 里安全取布尔（'true'/'false'） */
function optBool(options: Map<string, string>, key: string, def: boolean): boolean {
  const v: string | undefined = options.get(key);
  if (v === undefined) {
    return def;
  }
  return v === 'true';
}

/** 从选项的中文标签反查索引 */
function indexOf(choices: string[], value: string | undefined, defIndex: number): number {
  if (value === undefined) {
    return defIndex;
  }
  const i: number = choices.indexOf(value);
  return i >= 0 ? i : defIndex;
}

/** 进制名称 → 数字 */
function baseNum(name: string | undefined): number {
  if (name === '二进制') { return 2; }
  if (name === '八进制') { return 8; }
  if (name === '十六进制') { return 16; }
  return 10;
}

/** 单位类别名称 → 枚举 */
function unitKind(name: string | undefined): UnitKind {
  if (name === '重量') { return UnitKind.Weight; }
  if (name === '温度') { return UnitKind.Temperature; }
  if (name === '面积') { return UnitKind.Area; }
  if (name === '体积') { return UnitKind.Volume; }
  if (name === '时间') { return UnitKind.Time; }
  if (name === '数据') { return UnitKind.Data; }
  if (name === '速度') { return UnitKind.Speed; }
  return UnitKind.Length;
}

/** 执行工具（异步，因为哈希用到了异步 API） */
export async function executeTool(def: ToolDef, input: string,
  options: Map<string, string>): Promise<string> {
  const action: string = def.action;

  // ---------- 文本处理 ----------
  if (action === 'case') {
    const modes: CaseMode[] = [
      CaseMode.Upper, CaseMode.Lower, CaseMode.Title, CaseMode.Camel,
      CaseMode.Pascal, CaseMode.Snake, CaseMode.Kebab
    ];
    return convertCase(input, modes[indexOf(
      ['全大写', '全小写', '标题大小写', '驼峰 camelCase', '帕斯卡 PascalCase',
        '蛇形 snake_case', '短横线 kebab-case'], options.get('mode'), 2)]);
  }
  if (action === 'width') {
    return convertWidth(input, options.get('mode') === '转全角');
  }
  if (action === 'stats') {
    return textStats(input);
  }
  if (action === 'lines') {
    const ops: LineOp[] = [
      LineOp.Dedup, LineOp.SortAsc, LineOp.SortDesc, LineOp.RemoveEmpty,
      LineOp.TrimEach, LineOp.AddNumber, LineOp.RemoveNumber, LineOp.Reverse
    ];
    const choices: string[] = ['去重', '升序排序', '降序排序', '删除空行',
      '去除首尾空格', '添加行号', '移除行号', '反转顺序'];
    return processLines(input, ops[indexOf(choices, options.get('op'), 0)]);
  }
  if (action === 'whitespace') {
    const ops: WhiteOp[] = [
      WhiteOp.Trim, WhiteOp.CollapseSpaces, WhiteOp.RemoveAllSpace,
      WhiteOp.RemoveBlankLines, WhiteOp.ToLF, WhiteOp.ToCRLF
    ];
    const choices: string[] = ['去除首尾空白', '压缩连续空格', '删除所有空白',
      '删除空行', '转为 LF', '转为 CRLF'];
    return processWhitespace(input, ops[indexOf(choices, options.get('op'), 0)]);
  }
  if (action === 'reverse') {
    return reverseText(input);
  }
  if (action === 'replace') {
    return findReplace(input, options.get('from') ?? '', options.get('to') ?? '',
      optBool(options, 'regex', false), optBool(options, 'ignorecase', false));
  }
  if (action === 'pad') {
    const aligns: AlignMode[] = [AlignMode.Left, AlignMode.Right, AlignMode.Center];
    return padText(input, optInt(options, 'width', 20), options.get('fill') ?? ' ',
      aligns[indexOf(['左对齐', '右对齐', '居中'], options.get('align'), 2)]);
  }
  if (action === 'splitlen') {
    return splitByLength(input, optInt(options, 'len', 20));
  }
  if (action === 'repeat') {
    return repeatTimes(input, optInt(options, 'times', 3));
  }
  if (action === 'rot13') {
    return rot13(input);
  }
  if (action === 'morse') {
    return morseTool(input, options.get('mode') === '电码转文本' ? MorseMode.Decode : MorseMode.Encode);
  }
  if (action === 'wordfreq') {
    return wordFrequency(input, optBool(options, 'byline', false));
  }

  // ---------- 编码哈希 ----------
  if (action === 'base64') {
    return options.get('mode') === '解码' ? base64Decode(input) : base64Encode(input);
  }
  if (action === 'urlcode') {
    return options.get('mode') === '解码' ? urlDecode(input) : urlEncode(input);
  }
  if (action === 'htmlcode') {
    return options.get('mode') === '反转义' ? htmlDecode(input) : htmlEncode(input);
  }
  if (action === 'unicode') {
    return options.get('mode') === '反转义' ? unicodeUnescape(input) : unicodeEscape(input);
  }
  if (action === 'hash') {
    const algo: string = options.get('algo') ?? 'SHA-256';
    return await hashText(input, algo);
  }

  // ---------- 格式换算 ----------
  if (action === 'baseconvert') {
    return convertBase(input, baseNum(options.get('from')), baseNum(options.get('to')));
  }
  if (action === 'unit') {
    const v: number = parseFloat(input);
    if (Number.isNaN(v)) {
      return '请输入合法数值';
    }
    return convertUnit(v, unitKind(options.get('kind')),
      options.get('from') ?? '', options.get('to') ?? '');
  }
  if (action === 'timestamp') {
    return timeTool(input, options.get('mode') === '日期转时间戳' ? TimeMode.DateToTs : TimeMode.TsToDate);
  }
  if (action === 'nowts') {
    return nowTimestamp();
  }
  if (action === 'datediff') {
    return dateDiff(input);
  }
  if (action === 'color') {
    return colorTool(input);
  }
  if (action === 'calculator') {
    return calculator(input);
  }
  if (action === 'chineseamount') {
    return numberToChinese(input);
  }

  // ---------- 随机生成 ----------
  if (action === 'uuid') {
    return generateUuid(optInt(options, 'count', 5));
  }
  if (action === 'password') {
    return generatePassword(
      optInt(options, 'len', 16),
      optBool(options, 'lower', true),
      optBool(options, 'upper', true),
      optBool(options, 'digit', true),
      optBool(options, 'symbol', true),
      optInt(options, 'count', 3)
    );
  }
  if (action === 'pwdcheck') {
    return checkPasswordStrength(input);
  }
  if (action === 'randomnum') {
    return randomNumber(optInt(options, 'min', 1), optInt(options, 'max', 100),
      optInt(options, 'count', 10), optInt(options, 'decimals', 0));
  }
  if (action === 'randomhex') {
    return randomHex(optInt(options, 'len', 32));
  }

  // ---------- 开发工具 ----------
  if (action === 'json') {
    const ops: JsonOp[] = [JsonOp.Format, JsonOp.Minify, JsonOp.Validate];
    return jsonTool(input, ops[indexOf(['格式化', '压缩', '校验'], options.get('op'), 0)],
      optInt(options, 'indent', 2));
  }

  return `未知工具：${action}`;
}

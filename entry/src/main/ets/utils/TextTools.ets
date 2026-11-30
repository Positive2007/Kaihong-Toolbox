/**
 * 文本与编码工具集 —— 全部为纯字符串函数，不依赖任何系统权限。
 * 每个工具输入一段文本 + 可选参数，返回处理结果字符串。
 */

import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';

/** 大小写转换模式 */
export enum CaseMode {
  Upper,
  Lower,
  Title,
  Camel,
  Pascal,
  Snake,
  Kebab
}

/** 通用：按行拆分（兼容 \r\n / \n / \r） */
export function splitLines(text: string): string[] {
  if (text.length === 0) {
    return [];
  }
  return text.split(/\r\n|\n|\r/);
}

/** 大小写转换 */
export function convertCase(text: string, mode: CaseMode): string {
  switch (mode) {
    case CaseMode.Upper:
      return text.toUpperCase();
    case CaseMode.Lower:
      return text.toLowerCase();
    case CaseMode.Title:
      return text.replace(/\b\w/g, (c: string) => c.toUpperCase());
    case CaseMode.Camel:
    case CaseMode.Pascal:
    case CaseMode.Snake:
    case CaseMode.Kebab: {
      // 先把非字母数字当分隔符，切成单词
      const words: string[] = text
        .replace(/([a-z0-9])([A-Z])/g, '$1 $2')
        .split(/[^A-Za-z0-9\u4e00-\u9fa5]+/)
        .filter((w: string) => w.length > 0);
      if (mode === CaseMode.Snake) {
        return words.map((w: string) => w.toLowerCase()).join('_');
      }
      if (mode === CaseMode.Kebab) {
        return words.map((w: string) => w.toLowerCase()).join('-');
      }
      const titled: string[] = words.map((w: string) =>
        w.charAt(0).toUpperCase() + w.substring(1).toLowerCase());
      if (mode === CaseMode.Pascal) {
        return titled.join('');
      }
      // Camel：首字母小写
      if (titled.length === 0) {
        return '';
      }
      return titled[0].charAt(0).toLowerCase() + titled[0].substring(1) + titled.slice(1).join('');
    }
    default:
      return text;
  }
}

/** 全角 ↔ 半角 */
export function convertWidth(text: string, toFull: boolean): string {
  let out: string = '';
  for (let i: number = 0; i < text.length; i++) {
    const code: number = text.charCodeAt(i);
    if (toFull) {
      // 半角 33~126 → 全角
      if (code >= 33 && code <= 126) {
        out += String.fromCharCode(code + 0xFEE0);
      } else if (code === 32) {
        out += '\u3000';
      } else {
        out += text.charAt(i);
      }
    } else {
      if (code >= 0xFF01 && code <= 0xFF5E) {
        out += String.fromCharCode(code - 0xFEE0);
      } else if (code === 0x3000) {
        out += ' ';
      } else {
        out += text.charAt(i);
      }
    }
  }
  return out;
}

/** 文本统计 */
export function textStats(text: string): string {
  const lines: string[] = splitLines(text);
  const nonEmptyLines: number = lines.filter((l: string) => l.trim().length > 0).length;
  const chars: number = text.length;
  const charsNoSpace: number = text.replace(/\s/g, '').length;
  const words: number = (text.match(/[A-Za-z0-9\u4e00-\u9fa5]+/g) ?? []).length;
  const cnChars: number = (text.match(/[\u4e00-\u9fa5]/g) ?? []).length;
  const enWords: number = (text.match(/[A-Za-z]+/g) ?? []).length;
  const digits: number = (text.match(/\d/g) ?? []).length;
  const bytes: number = new util.TextEncoder().encodeInto(text).byteLength;
  return [
    `字符数（含空格）: ${chars}`,
    `字符数（不含空格）: ${charsNoSpace}`,
    `字节数（UTF-8）: ${bytes}`,
    `总行数: ${lines.length}`,
    `非空行数: ${nonEmptyLines}`,
    `中文字数: ${cnChars}`,
    `英文单词数: ${enWords}`,
    `数字个数: ${digits}`,
    `词/词组数: ${words}`
  ].join('\n');
}

/** 行处理工具 */
export enum LineOp {
  Dedup,
  SortAsc,
  SortDesc,
  Reverse,
  RemoveEmpty,
  TrimEach,
  AddNumber,
  RemoveNumber
}

export function processLines(text: string, op: LineOp): string {
  let lines: string[] = splitLines(text);
  switch (op) {
    case LineOp.Dedup: {
      const seen: Set<string> = new Set<string>();
      const out: string[] = [];
      for (const line of lines) {
        if (!seen.has(line)) {
          seen.add(line);
          out.push(line);
        }
      }
      return out.join('\n');
    }
    case LineOp.SortAsc:
      return lines.sort((a: string, b: string) => a.localeCompare(b)).join('\n');
    case LineOp.SortDesc:
      return lines.sort((a: string, b: string) => b.localeCompare(a)).join('\n');
    case LineOp.Reverse:
      return lines.reverse().join('\n');
    case LineOp.RemoveEmpty:
      return lines.filter((l: string) => l.trim().length > 0).join('\n');
    case LineOp.TrimEach:
      return lines.map((l: string) => l.trim()).join('\n');
    case LineOp.AddNumber:
      return lines.map((l: string, i: number) => `${i + 1}. ${l}`).join('\n');
    case LineOp.RemoveNumber:
      return lines.map((l: string) => l.replace(/^\s*\d+[.、)\]]\s*/, '')).join('\n');
    default:
      return text;
  }
}

/** 去空白工具 */
export enum WhiteOp {
  Trim,
  CollapseSpaces,
  RemoveAllSpace,
  RemoveBlankLines,
  ToLF,
  ToCRLF
}

export function processWhitespace(text: string, op: WhiteOp): string {
  switch (op) {
    case WhiteOp.Trim:
      return text.trim();
    case WhiteOp.CollapseSpaces:
      return text.replace(/[ \t]+/g, ' ');
    case WhiteOp.RemoveAllSpace:
      return text.replace(/\s/g, '');
    case WhiteOp.RemoveBlankLines:
      return text.split(/\r?\n/).filter((l: string) => l.trim().length > 0).join('\n');
    case WhiteOp.ToLF:
      return text.replace(/\r\n/g, '\n');
    case WhiteOp.ToCRLF:
      return text.replace(/\r?\n/g, '\r\n');
    default:
      return text;
  }
}

/** 文本反转（按 Unicode 码点，避免拆散 emoji） */
export function reverseText(text: string): string {
  const chars: string[] = Array.from(text);
  return chars.reverse().join('');
}

/** 查找替换（支持普通/正则） */
export function findReplace(text: string, from: string, to: string, useRegex: boolean,
  caseInsensitive: boolean): string {
  if (from.length === 0) {
    return text;
  }
  if (useRegex) {
    const flags: string = caseInsensitive ? 'gi' : 'g';
    try {
      const re: RegExp = new RegExp(from, flags);
      return text.replace(re, to);
    } catch (e) {
      return `正则错误：${JSON.stringify(e)}`;
    }
  }
  if (!caseInsensitive) {
    return text.split(from).join(to);
  }
  const lowerText: string = text.toLowerCase();
  const lowerFrom: string = from.toLowerCase();
  let out: string = '';
  let i: number = 0;
  while (i < text.length) {
    if (lowerText.substring(i, i + lowerFrom.length) === lowerFrom) {
      out += to;
      i += from.length;
    } else {
      out += text.charAt(i);
      i++;
    }
  }
  return out;
}

/** 文本对齐/填充 */
export enum AlignMode {
  Left,
  Right,
  Center
}

export function padText(text: string, width: number, fill: string, mode: AlignMode): string {
  const ch: string = fill.length > 0 ? fill.charAt(0) : ' ';
  const len: number = Array.from(text).length;
  if (width <= len) {
    return text;
  }
  const total: number = width - len;
  const left: number = mode === AlignMode.Right ? total :
    (mode === AlignMode.Center ? Math.floor(total / 2) : 0);
  const right: number = total - left;
  return ch.repeat(left) + text + ch.repeat(right);
}

/** Base64 编码/解码 */
export function base64Encode(text: string): string {
  const data: Uint8Array = new util.TextEncoder().encodeInto(text);
  const helper: util.Base64Helper = new util.Base64Helper();
  return helper.encodeToStringSync(data);
}

export function base64Decode(text: string): string {
  try {
    const helper: util.Base64Helper = new util.Base64Helper();
    const bytes: Uint8Array = helper.decodeSync(text);
    return new util.TextDecoder('utf-8').decodeToString(bytes);
  } catch (e) {
    return `解码失败：内容不是合法的 Base64`;
  }
}

/** URL 编解码 */
export function urlEncode(text: string): string {
  return encodeURIComponent(text);
}

export function urlDecode(text: string): string {
  try {
    return decodeURIComponent(text);
  } catch (e) {
    return `解码失败：内容不是合法的 URL 编码`;
  }
}

/** HTML 实体编解码 */
export function htmlEncode(text: string): string {
  return text.replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

export function htmlDecode(text: string): string {
  return text.replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/&#0?39;/g, "'")
    .replace(/&nbsp;/g, ' ')
    .replace(/&amp;/g, '&');
}

/** Unicode 转义 / 反转义 */
export function unicodeEscape(text: string): string {
  let out: string = '';
  for (const ch of text) {
    const code: number = ch.codePointAt(0) ?? 0;
    out += code > 0xFFFF ? `\\u{${code.toString(16)}}` : `\\u${code.toString(16).padStart(4, '0')}`;
  }
  return out;
}

export function unicodeUnescape(text: string): string {
  try {
    // 处理 \uXXXX 与 \u{XXXXX}
    return text
      .replace(/\\u\{([0-9a-fA-F]+)\}/g, (_m: string, hex: string) =>
        String.fromCodePoint(parseInt(hex, 16)))
      .replace(/\\u([0-9a-fA-F]{4})/g, (_m: string, hex: string) =>
        String.fromCharCode(parseInt(hex, 16)));
  } catch (e) {
    return `反转义失败：${JSON.stringify(e)}`;
  }
}

/** JSON 格式化 / 压缩 / 校验 */
export enum JsonOp {
  Format,
  Minify,
  Validate
}

export function jsonTool(text: string, op: JsonOp, indentSpaces: number): string {
  try {
    const obj: object = JSON.parse(text) as object;
    if (op === JsonOp.Validate) {
      return '✅ JSON 格式合法';
    }
    if (op === JsonOp.Minify) {
      return JSON.stringify(obj);
    }
    const indent: string = ' '.repeat(Math.max(0, Math.min(8, indentSpaces)));
    return JSON.stringify(obj, null, indent);
  } catch (e) {
    const err: BusinessError = e as BusinessError;
    return `❌ JSON 解析失败：${err.message ?? JSON.stringify(e)}`;
  }
}

/** 哈希：MD5 / SHA-256 / SHA-512（异步，返回 Promise） */
export async function hashText(text: string, algorithm: string): Promise<string> {
  try {
    let alg: string = 'SHA256';
    if (algorithm === 'MD5') {
      alg = 'MD5';
    } else if (algorithm === 'SHA512') {
      alg = 'SHA512';
    }
    const md: cryptoFramework.Md = cryptoFramework.createMd(alg);
    const data: Uint8Array = new util.TextEncoder().encodeInto(text);
    const input: cryptoFramework.DataBlob = { data: data };
    await md.update(input);
    const digest: cryptoFramework.DataBlob = await md.digest();
    const hex: string = Array.from(digest.data)
      .map((b: number) => b.toString(16).padStart(2, '0')).join('');
    return `${alg} (${text.length} 字符):\n${hex}`;
  } catch (e) {
    return `哈希失败：${JSON.stringify(e)}`;
  }
}

/** 摩尔斯电码 */
const MORSE_TABLE: Map<string, string> = new Map<string, string>([
  ['A', '.-'], ['B', '-...'], ['C', '-.-.'], ['D', '-..'], ['E', '.'], ['F', '..-.'],
  ['G', '--.'], ['H', '....'], ['I', '..'], ['J', '.---'], ['K', '-.-'], ['L', '.-..'],
  ['M', '--'], ['N', '-.'], ['O', '---'], ['P', '.--.'], ['Q', '--.-'], ['R', '.-.'],
  ['S', '...'], ['T', '-'], ['U', '..-'], ['V', '...-'], ['W', '.--'], ['X', '-..-'],
  ['Y', '-.--'], ['Z', '--..'],
  ['0', '-----'], ['1', '.----'], ['2', '..---'], ['3', '...--'], ['4', '....-'],
  ['5', '.....'], ['6', '-....'], ['7', '--...'], ['8', '---..'], ['9', '----.'],
  ['.', '.-.-.-'], [',', '--..--'], ['?', '..--..'], ['!', '-.-.--'], ['/', '-..-.'],
  ['-', '-....-'], ['(', '-.--.'], [')', '-.--.-'], ['&', '.-...'], [':', '---...'],
  [';', '-.-.-.'], ['=', '-...-'], ['+', '.-.-.'], ['@', '.--.-.'], ['"', '.-..-.']
]);
const MORSE_REVERSE: Map<string, string> = new Map<string, string>();
MORSE_TABLE.forEach((v: string, k: string) => MORSE_REVERSE.set(v, k));

export enum MorseMode {
  Encode,
  Decode
}

export function morseTool(text: string, mode: MorseMode): string {
  if (mode === MorseMode.Encode) {
    const out: string[] = [];
    for (const ch of text.toUpperCase()) {
      if (ch === ' ') {
        out.push('/');
      } else {
        const code: string | undefined = MORSE_TABLE.get(ch);
        out.push(code ?? '');
      }
    }
    return out.filter((s: string) => s.length > 0).join(' ');
  }
  const out: string[] = [];
  for (const token of text.trim().split(/\s+/)) {
    if (token === '/') {
      out.push(' ');
    } else {
      out.push(MORSE_REVERSE.get(token) ?? '?');
    }
  }
  return out.join('');
}

/** ROT13 */
export function rot13(text: string): string {
  return text.replace(/[A-Za-z]/g, (c: string) => {
    const base: number = c <= 'Z' ? 65 : 97;
    return String.fromCharCode((c.charCodeAt(0) - base + 13) % 26 + base);
  });
}

/** 字符串重复 */
export function repeatTimes(text: string, times: number): string {
  const n: number = Math.max(0, Math.min(10000, times));
  return text.repeat(n);
}

/** 文本分片：按固定长度切行 */
export function splitByLength(text: string, length: number): string {
  const n: number = Math.max(1, Math.min(10000, length));
  const out: string[] = [];
  for (let i: number = 0; i < text.length; i += n) {
    out.push(text.substring(i, i + n));
  }
  return out.join('\n');
}

/**
 * 数值换算与生成工具集 —— 纯计算，零权限。
 */

import { util } from '@kit.ArkTS';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';

/** 进制转换：在 2/8/10/16 之间互转 */
export function convertBase(text: string, fromBase: number, toBase: number): string {
  try {
    const trimmed: string = text.trim();
    if (trimmed.length === 0) {
      return '请输入数字';
    }
    // 用 BigInt 支持大数；负数单独处理
    const neg: boolean = trimmed.startsWith('-');
    const body: string = neg ? trimmed.substring(1).replace(/^0[xXoObB]/, '') :
      trimmed.replace(/^0[xXoObB]/, '');
    const value: bigint = BigInt(`0x${parseRadix(body, fromBase).toString(16)}`);
    const signed: bigint = neg ? -value : value;
    let out: string;
    if (toBase === 2) {
      out = signed.toString(2);
    } else if (toBase === 8) {
      out = signed.toString(8);
    } else if (toBase === 16) {
      out = signed.toString(16).toUpperCase();
    } else {
      out = signed.toString(10);
    }
    const label: string = toBase === 2 ? '0b' : (toBase === 8 ? '0o' : (toBase === 16 ? '0x' : ''));
    return `${label}${out}`;
  } catch (e) {
    return `转换失败：请确认输入是合法的 ${fromBase} 进制数字`;
  }
}

/** 按指定进制把字符串解析为 bigint */
function parseRadix(s: string, radix: number): bigint {
  let result: bigint = 0n;
  const digits: string = '0123456789abcdefghijklmnopqrstuvwxyz';
  for (const ch of s.toLowerCase()) {
    const d: number = digits.indexOf(ch);
    if (d < 0 || d >= radix) {
      throw new Error('bad digit');
    }
    result = result * BigInt(radix) + BigInt(d);
  }
  return result;
}

/** 单位换算类别 */
export enum UnitKind {
  Length,
  Weight,
  Temperature,
  Area,
  Volume,
  Time,
  Data,
  Speed
}

/** 单位换算，输入 value + from/to 单位名（中文或符号） */
export function convertUnit(value: number, kind: UnitKind, from: string, to: string): string {
  if (from === to) {
    return `${value} ${from} = ${value} ${to}`;
  }
  // 温度单独处理（非线性）
  if (kind === UnitKind.Temperature) {
    const celsius: number = toCelsius(value, from);
    if (Number.isNaN(celsius)) {
      return '不支持的温度单位';
    }
    const result: number = fromCelsius(celsius, to);
    return `${value} ${from} = ${formatNum(result)} ${to}`;
  }
  const factors: Map<string, number> = unitFactors(kind);
  const f: number | undefined = factors.get(from);
  const t: number | undefined = factors.get(to);
  if (f === undefined || t === undefined) {
    return '不支持的单位';
  }
  const result: number = value * f / t;
  return `${value} ${from} = ${formatNum(result)} ${to}`;
}

function toCelsius(v: number, unit: string): number {
  if (unit === '摄氏度' || unit === '°C' || unit === 'C') {
    return v;
  }
  if (unit === '华氏度' || unit === '°F' || unit === 'F') {
    return (v - 32) * 5 / 9;
  }
  if (unit === '开尔文' || unit === 'K') {
    return v - 273.15;
  }
  return NaN;
}

function fromCelsius(c: number, unit: string): number {
  if (unit === '摄氏度' || unit === '°C' || unit === 'C') {
    return c;
  }
  if (unit === '华氏度' || unit === '°F' || unit === 'F') {
    return c * 9 / 5 + 32;
  }
  if (unit === '开尔文' || unit === 'K') {
    return c + 273.15;
  }
  return NaN;
}

/** 各单位的"换算成基准单位"系数 */
function unitFactors(kind: UnitKind): Map<string, number> {
  const m: Map<string, number> = new Map<string, number>();
  if (kind === UnitKind.Length) {
    // 基准：米
    m.set('米', 1); m.set('m', 1); m.set('km', 1000); m.set('千米', 1000);
    m.set('厘米', 0.01); m.set('cm', 0.01); m.set('毫米', 0.001); m.set('mm', 0.001);
    m.set('微米', 0.000001); m.set('nm', 0.000000001);
    m.set('公里', 1000); m.set('里', 500); m.set('丈', 3.3333333);
    m.set('尺', 0.3333333); m.set('寸', 0.0333333);
    m.set('英寸', 0.0254); m.set('in', 0.0254); m.set('英尺', 0.3048); m.set('ft', 0.3048);
    m.set('码', 0.9144); m.set('yd', 0.9144); m.set('英里', 1609.344); m.set('mi', 1609.344);
    m.set('海里', 1852); m.set('光年', 9.4607e15);
  } else if (kind === UnitKind.Weight) {
    // 基准：千克
    m.set('千克', 1); m.set('kg', 1); m.set('公斤', 1); m.set('克', 0.001); m.set('g', 0.001);
    m.set('毫克', 0.000001); m.set('mg', 0.000001); m.set('吨', 1000); m.set('t', 1000);
    m.set('斤', 0.5); m.set('两', 0.05); m.set('钱', 0.005);
    m.set('磅', 0.45359237); m.set('lb', 0.45359237); m.set('盎司', 0.028349523); m.set('oz', 0.028349523);
    m.set('克拉', 0.0002); m.set('ct', 0.0002);
  } else if (kind === UnitKind.Area) {
    m.set('平方米', 1); m.set('m²', 1); m.set('m2', 1);
    m.set('平方千米', 1000000); m.set('km²', 1000000);
    m.set('平方厘米', 0.0001); m.set('cm²', 0.0001);
    m.set('平方毫米', 0.000001); m.set('mm²', 0.000001);
    m.set('公顷', 10000); m.set('ha', 10000); m.set('亩', 666.6667);
    m.set('平方英尺', 0.092903); m.set('ft²', 0.092903);
    m.set('平方英寸', 0.00064516); m.set('in²', 0.00064516);
    m.set('英亩', 4046.856); m.set('acre', 4046.856);
  } else if (kind === UnitKind.Volume) {
    m.set('升', 1); m.set('L', 1); m.set('l', 1);
    m.set('毫升', 0.001); m.set('mL', 0.001); m.set('ml', 0.001);
    m.set('立方米', 1000); m.set('m³', 1000);
    m.set('立方厘米', 0.001); m.set('cm³', 0.001); m.set('cc', 0.001);
    m.set('加仑(美)', 3.785411784); m.set('gal', 3.785411784);
    m.set('加仑(英)', 4.54609);
    m.set('品脱', 0.473176); m.set('夸脱', 0.946353);
    m.set('杯', 0.236588); m.set('汤匙', 0.0147868); m.set('茶匙', 0.00492892);
  } else if (kind === UnitKind.Time) {
    m.set('秒', 1); m.set('s', 1); m.set('毫秒', 0.001); m.set('ms', 0.001);
    m.set('微秒', 0.000001); m.set('µs', 0.000001);
    m.set('分钟', 60); m.set('分', 60); m.set('min', 60);
    m.set('小时', 3600); m.set('时', 3600); m.set('h', 3600);
    m.set('天', 86400); m.set('日', 86400); m.set('d', 86400);
    m.set('周', 604800); m.set('月', 2629800); m.set('年', 31557600);
  } else if (kind === UnitKind.Data) {
    m.set('字节', 1); m.set('B', 1); m.set('byte', 1);
    m.set('KB', 1024); m.set(' KiB', 1024); m.set('kB', 1000);
    m.set('MB', 1048576); m.set('MiB', 1048576); m.set('mB', 1000000);
    m.set('GB', 1073741824); m.set('GiB', 1073741824); m.set('gB', 1000000000);
    m.set('TB', 1099511627776); m.set('TiB', 1099511627776);
    m.set('bit', 0.125); m.set('比特', 0.125);
    m.set('Kbit', 128); m.set('Mbit', 131072); m.set('Gbit', 134217728);
  } else if (kind === UnitKind.Speed) {
    m.set('米/秒', 1); m.set('m/s', 1);
    m.set('千米/时', 0.2777778); m.set('km/h', 0.2777778); m.set('公里/小时', 0.2777778);
    m.set('英里/时', 0.44704); m.set('mph', 0.44704);
    m.set('英尺/秒', 0.3048); m.set('ft/s', 0.3048);
    m.set('节', 0.514444); m.set('knot', 0.514444);
    m.set('马赫', 340.29); m.set('Ma', 340.29);
  }
  return m;
}

/** 格式化数字：避免长小数 */
export function formatNum(n: number): string {
  if (!Number.isFinite(n)) {
    return '无效';
  }
  if (n === 0) {
    return '0';
  }
  const abs: number = Math.abs(n);
  if (abs >= 1e15 || abs < 1e-9) {
    return n.toExponential(6);
  }
  // 保留最多 10 位小数
  return parseFloat(n.toFixed(10)).toString();
}

/** 时间戳 ↔ 日期 */
export enum TimeMode {
  TsToDate,
  DateToTs
}

export function timeTool(text: string, mode: TimeMode): string {
  const trimmed: string = text.trim();
  if (mode === TimeMode.TsToDate) {
    let ts: number = NaN;
    if (/^\d+$/.test(trimmed)) {
      ts = Number(trimmed);
      // 自动判断秒/毫秒
      if (trimmed.length <= 10) {
        ts *= 1000;
      }
    } else {
      ts = Date.parse(trimmed);
    }
    if (Number.isNaN(ts)) {
      return '无法解析时间戳';
    }
    const d: Date = new Date(ts);
    const pad = (n: number): string => n.toString().padStart(2, '0');
    const local: string = `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ` +
      `${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;
    const utc: string = `${d.getUTCFullYear()}-${pad(d.getUTCMonth() + 1)}-${pad(d.getUTCDate())} ` +
      `${pad(d.getUTCHours())}:${pad(d.getUTCMinutes())}:${pad(d.getUTCSeconds())} UTC`;
    const weeks: string[] = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];
    return [
      `本地时间: ${local} (${weeks[d.getDay()]})`,
      `UTC 时间: ${utc}`,
      `ISO 8601: ${d.toISOString()}`,
      `毫秒时间戳: ${d.getTime()}`,
      `秒时间戳: ${Math.floor(d.getTime() / 1000)}`
    ].join('\n');
  }
  // Date → 时间戳
  const ts: number = Date.parse(trimmed);
  if (Number.isNaN(ts)) {
    return '无法解析日期，试试 2026-11-24 21:00:00 或 2026/11/24';
  }
  return [
    `毫秒时间戳: ${ts}`,
    `秒时间戳: ${Math.floor(ts / 1000)}`,
    `对应本地时间: ${new Date(ts).toLocaleString()}`
  ].join('\n');
}

/** 当前时间戳 */
export function nowTimestamp(): string {
  const now: number = Date.now();
  const d: Date = new Date(now);
  return `当前时间戳\n毫秒: ${now}\n秒: ${Math.floor(now / 1000)}\n本地时间: ${d.toLocaleString()}\nISO: ${d.toISOString()}`;
}

/** 日期差值（两个日期之间相差天数） */
export function dateDiff(text: string): string {
  const parts: string[] = text.split(/[\s,，;；]+/).filter((s: string) => s.length > 0);
  if (parts.length < 2) {
    return '请输入两个日期，用空格或逗号分隔';
  }
  const a: number = Date.parse(parts[0]);
  const b: number = Date.parse(parts[1]);
  if (Number.isNaN(a) || Number.isNaN(b)) {
    return '日期格式无法解析';
  }
  const diffMs: number = b - a;
  const days: number = diffMs / 86400000;
  let out: string = `相差 ${formatNum(Math.abs(days))} 天`;
  out += `\n相差 ${formatNum(Math.abs(diffMs) / 3600000)} 小时`;
  out += `\n相差 ${formatNum(Math.abs(diffMs) / 60000)} 分钟`;
  out += `\n${days >= 0 ? '后者晚于前者' : '后者早于前者'}`;
  // 按年月日拆解
  const start: Date = new Date(Math.min(a, b));
  const end: Date = new Date(Math.max(a, b));
  let years: number = end.getFullYear() - start.getFullYear();
  let months: number = end.getMonth() - start.getMonth();
  let daysPart: number = end.getDate() - start.getDate();
  if (daysPart < 0) {
    months--;
    daysPart += new Date(end.getFullYear(), end.getMonth(), 0).getDate();
  }
  if (months < 0) {
    years--;
    months += 12;
  }
  out += `\n约 ${years} 年 ${months} 个月 ${daysPart} 天`;
  return out;
}

/** UUID v4 生成（使用 cryptoFramework 安全随机） */
export function generateUuid(count: number): string {
  const n: number = Math.max(1, Math.min(100, count));
  const out: string[] = [];
  for (let i: number = 0; i < n; i++) {
    const bytes: Uint8Array = randomBytes(16);
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    const hex: string = Array.from(bytes).map((b: number) => b.toString(16).padStart(2, '0')).join('');
    out.push(`${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-` +
      `${hex.substring(16, 20)}-${hex.substring(20, 32)}`);
  }
  return out.join('\n');
}

/** 随机字节 */
export function randomBytes(len: number): Uint8Array {
  const out: Uint8Array = new Uint8Array(len);
  // cryptoFramework 安全随机源
  try {
    const rand: cryptoFramework.Random = cryptoFramework.createRandom();
    const blob: cryptoFramework.DataBlob = rand.generateRandomSync(len);
    const data: Uint8Array = blob.data;
    const n: number = Math.min(len, data.length);
    for (let i: number = 0; i < n; i++) {
      out[i] = data[i];
    }
    // 若长度不足，用 Math.random 补齐
    for (let i: number = n; i < len; i++) {
      out[i] = Math.floor(Math.random() * 256);
    }
  } catch (e) {
    for (let i: number = 0; i < len; i++) {
      out[i] = Math.floor(Math.random() * 256);
    }
  }
  return out;
}

/** 字符集常量 */
export const CHARSET_LOWER: string = 'abcdefghijklmnopqrstuvwxyz';
export const CHARSET_UPPER: string = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
export const CHARSET_DIGIT: string = '0123456789';
export const CHARSET_SYMBOL: string = '!@#$%^&*()-_=+[]{};:,.?/';

/** 强密码生成 */
export function generatePassword(length: number, useLower: boolean, useUpper: boolean,
  useDigit: boolean, useSymbol: boolean, count: number): string {
  let pool: string = '';
  if (useLower) { pool += CHARSET_LOWER; }
  if (useUpper) { pool += CHARSET_UPPER; }
  if (useDigit) { pool += CHARSET_DIGIT; }
  if (useSymbol) { pool += CHARSET_SYMBOL; }
  if (pool.length === 0) { return '请至少选择一种字符集'; }
  const len: number = Math.max(4, Math.min(128, length));
  const n: number = Math.max(1, Math.min(50, count));
  const out: string[] = [];
  for (let c: number = 0; c < n; c++) {
    const bytes: Uint8Array = randomBytes(len);
    let pwd: string = '';
    for (let i: number = 0; i < len; i++) {
      pwd += pool.charAt(bytes[i] % pool.length);
    }
    out.push(pwd);
  }
  return out.join('\n');
}

/** 密码强度评估 */
export function checkPasswordStrength(pwd: string): string {
  if (pwd.length === 0) {
    return '请输入密码';
  }
  let score: number = 0;
  const hasLower: boolean = /[a-z]/.test(pwd);
  const hasUpper: boolean = /[A-Z]/.test(pwd);
  const hasDigit: boolean = /\d/.test(pwd);
  const hasSymbol: boolean = /[^A-Za-z0-9]/.test(pwd);
  if (pwd.length >= 8) { score++; }
  if (pwd.length >= 12) { score++; }
  if (pwd.length >= 16) { score++; }
  if (hasLower && hasUpper) { score++; }
  if (hasDigit) { score++; }
  if (hasSymbol) { score++; }
  const labels: string[] = ['很弱', '弱', '一般', '较强', '强', '很强', '极强'];
  const level: number = Math.min(labels.length - 1, score);
  return [
    `密码: ${'*'.repeat(Math.min(pwd.length, 32))}`,
    `长度: ${pwd.length}`,
    `强度: ${labels[level]} (${score}/6)`,
    `包含小写字母: ${hasLower ? '是' : '否'}`,
    `包含大写字母: ${hasUpper ? '是' : '否'}`,
    `包含数字: ${hasDigit ? '是' : '否'}`,
    `包含符号: ${hasSymbol ? '是' : '否'}`,
    `预估字符集组合: ${(hasLower ? 26 : 0) + (hasUpper ? 26 : 0) + (hasDigit ? 10 : 0) + (hasSymbol ? 30 : 0)}`
  ].join('\n');
}

/** 颜色格式转换：HEX ↔ RGB ↔ HSL */
export function colorTool(text: string): string {
  const t: string = text.trim().replace(/^#/, '');
  let r: number = 0;
  let g: number = 0;
  let b: number = 0;
  if (/^[0-9a-fA-F]{6}$/.test(t)) {
    r = parseInt(t.substring(0, 2), 16);
    g = parseInt(t.substring(2, 4), 16);
    b = parseInt(t.substring(4, 6), 16);
  } else if (/^[0-9a-fA-F]{3}$/.test(t)) {
    r = parseInt(t.charAt(0) + t.charAt(0), 16);
    g = parseInt(t.charAt(1) + t.charAt(1), 16);
    b = parseInt(t.charAt(2) + t.charAt(2), 16);
  } else if (/^\d{1,3}[,，\s]+\d{1,3}[,，\s]+\d{1,3}$/.test(text.trim())) {
    const nums: number[] = text.trim().split(/[,，\s]+/).map((s: string) => parseInt(s));
    r = Math.max(0, Math.min(255, nums[0]));
    g = Math.max(0, Math.min(255, nums[1]));
    b = Math.max(0, Math.min(255, nums[2]));
  } else {
    return '格式不支持。请输入 HEX（#FF5722 或 F57）或 RGB（255,87,34）';
  }
  const hex: string = '#' + [r, g, b].map((n: number) => n.toString(16).padStart(2, '0')).join('').toUpperCase();
  // RGB → HSL
  const rn: number = r / 255;
  const gn: number = g / 255;
  const bn: number = b / 255;
  const max: number = Math.max(rn, gn, bn);
  const min: number = Math.min(rn, gn, bn);
  const l: number = (max + min) / 2;
  let h: number = 0;
  let s: number = 0;
  if (max !== min) {
    const d: number = max - min;
    s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
    if (max === rn) {
      h = (gn - bn) / d + (gn < bn ? 6 : 0);
    } else if (max === gn) {
      h = (bn - rn) / d + 2;
    } else {
      h = (rn - gn) / d + 4;
    }
    h *= 60;
  }
  return [
    `HEX: ${hex}`,
    `RGB: rgb(${r}, ${g}, ${b})`,
    `HSL: hsl(${Math.round(h)}, ${Math.round(s * 100)}%, ${Math.round(l * 100)}%)`,
    `反向色: #${[255 - r, 255 - g, 255 - b].map((n: number) => n.toString(16).padStart(2, '0')).join('').toUpperCase()}`,
    `亮度(感知): ${Math.round(0.299 * r + 0.587 * g + 0.114 * b)}`
  ].join('\n');
}

/** 简单表达式计算器（四则 + 括号 + 幂，不用 eval） */
export function calculator(expr: string): string {
  try {
    const cleaned: string = expr.replace(/\s/g, '')
      .replace(/×/g, '*').replace(/÷/g, '/').replace(/^π/g, String(Math.PI))
      .replace(/π/g, String(Math.PI)).replace(/e(?![a-zA-Z])/g, String(Math.E));
    if (!/^[0-9+\-*/().%^eE]+$/.test(cleaned)) {
      return '只支持数字和 + - * / ( ) % ^ 运算';
    }
    // 把 ^ 转成 ** 不合法，用自定义递归下降解析
    const value: number = parseExpression(cleaned);
    return [
      `表达式: ${expr}`,
      `结果: ${formatNum(value)}`
    ].join('\n');
  } catch (e) {
    return `计算失败：表达式可能不合法`;
  }
}

/** 递归下降解析四则运算（用类实现，避免 ArkTS 禁止的嵌套函数） */
class ExprParser {
  private s: string;
  private pos: number = 0;

  constructor(s: string) {
    this.s = s;
  }

  private skip(): void {
    while (this.pos < this.s.length && this.s.charAt(this.pos) === ' ') { this.pos++; }
  }

  parse(): number {
    return this.parseAddSub();
  }

  private parseAddSub(): number {
    let v: number = this.parseMulDiv();
    while (this.pos < this.s.length && (this.s.charAt(this.pos) === '+' || this.s.charAt(this.pos) === '-')) {
      const op: string = this.s.charAt(this.pos++);
      const rhs: number = this.parseMulDiv();
      v = op === '+' ? v + rhs : v - rhs;
    }
    return v;
  }

  private parseMulDiv(): number {
    let v: number = this.parsePower();
    while (this.pos < this.s.length &&
      (this.s.charAt(this.pos) === '*' || this.s.charAt(this.pos) === '/' || this.s.charAt(this.pos) === '%')) {
      const op: string = this.s.charAt(this.pos++);
      const rhs: number = this.parsePower();
      if (op === '*') { v *= rhs; }
      if (op === '/') { v /= rhs; }
      if (op === '%') { v %= rhs; }
    }
    return v;
  }

  private parsePower(): number {
    const base: number = this.parseUnary();
    if (this.pos < this.s.length && this.s.charAt(this.pos) === '^') {
      this.pos++;
      return Math.pow(base, this.parsePower());
    }
    return base;
  }

  private parseUnary(): number {
    if (this.pos < this.s.length && this.s.charAt(this.pos) === '-') {
      this.pos++;
      return -this.parseUnary();
    }
    if (this.pos < this.s.length && this.s.charAt(this.pos) === '+') {
      this.pos++;
      return this.parseUnary();
    }
    return this.parsePrimary();
  }

  private parsePrimary(): number {
    this.skip();
    if (this.pos < this.s.length && this.s.charAt(this.pos) === '(') {
      this.pos++;
      const v: number = this.parseAddSub();
      this.skip();
      if (this.pos < this.s.length && this.s.charAt(this.pos) === ')') { this.pos++; }
      return v;
    }
    const start: number = this.pos;
    while (this.pos < this.s.length && /[0-9.eE]/.test(this.s.charAt(this.pos))) { this.pos++; }
    const num: number = parseFloat(this.s.substring(start, this.pos));
    if (Number.isNaN(num)) { throw new Error('bad number'); }
    return num;
  }
}

/** 递归下降解析四则运算 */
function parseExpression(s: string): number {
  const parser: ExprParser = new ExprParser(s);
  return parser.parse();
}

/** 数字转中文大写金额 */
export function numberToChinese(text: string): string {
  const n: number = parseFloat(text);
  if (Number.isNaN(n)) {
    return '请输入合法数字';
  }
  const digits: string[] = ['零', '壹', '贰', '叁', '肆', '伍', '陆', '柒', '捌', '玖'];
  const units: string[] = ['', '拾', '佰', '仟'];
  const bigUnits: string[] = ['', '万', '亿', '兆'];
  const neg: boolean = n < 0;
  const abs: number = Math.abs(n);
  const intPart: number = Math.floor(abs);
  const decPart: number = Math.round((abs - intPart) * 100);
  const intStr: string = intPart.toString();
  let out: string = '';
  if (intStr.length > 13) {
    return '数字过大，暂不支持';
  }
  // 按四位分组
  const groups: string[] = [];
  for (let end: number = intStr.length; end > 0; end -= 4) {
    groups.unshift(intStr.substring(Math.max(0, end - 4), end));
  }
  for (let i: number = 0; i < groups.length; i++) {
    const group: string = groups[i];
    const bigIdx: number = groups.length - 1 - i;
    let groupText: string = '';
    for (let j: number = 0; j < group.length; j++) {
      const d: number = parseInt(group.charAt(j));
      const u: string = units[group.length - 1 - j];
      if (d === 0) {
        if (!groupText.endsWith('零') && groupText.length > 0) { groupText += '零'; }
      } else {
        groupText = groupText.replace(/零+$/, '') + digits[d] + u;
      }
    }
    groupText = groupText.replace(/零+$/, '');
    if (groupText.length > 0) {
      out += groupText + bigUnits[bigIdx];
    }
  }
  out = out.replace(/零+/g, '零').replace(/^零/, '').replace(/零$/, '');
  if (out.length === 0) { out = '零'; }
  out += '元';
  if (decPart > 0) {
    const jiao: number = Math.floor(decPart / 10);
    const fen: number = decPart % 10;
    if (jiao > 0) { out += digits[jiao] + '角'; }
    if (fen > 0) { out += digits[fen] + '分'; }
  } else {
    out += '整';
  }
  return (neg ? '负' : '') + out;
}

/** 随机数生成 */
export function randomNumber(min: number, max: number, count: number, decimals: number): string {
  const lo: number = Math.min(min, max);
  const hi: number = Math.max(min, max);
  const n: number = Math.max(1, Math.min(1000, count));
  const out: string[] = [];
  for (let i: number = 0; i < n; i++) {
    const v: number = decimals > 0 ? lo + Math.random() * (hi - lo) :
      Math.floor(lo + Math.random() * (hi - lo + 1));
    out.push(decimals > 0 ? v.toFixed(Math.min(decimals, 10)) : v.toString());
  }
  return out.join('\n');
}

/** 文本去重计数（词频统计） */
export function wordFrequency(text: string, splitByLine: boolean): string {
  const tokens: string[] = splitByLine ?
    splitTextToLines(text) :
    (text.match(/[A-Za-z0-9\u4e00-\u9fa5]+/g) ?? []);
  const freq: Map<string, number> = new Map<string, number>();
  for (const t of tokens) {
    const key: string = t.trim();
    if (key.length === 0) { continue; }
    freq.set(key, (freq.get(key) ?? 0) + 1);
  }
  const entries: Array<[string, number]> = Array.from(freq.entries());
  entries.sort((a: [string, number], b: [string, number]) => b[1] - a[1]);
  if (entries.length === 0) {
    return '没有可统计的内容';
  }
  const out: string[] = entries.slice(0, 200).map((e: [string, number]) => `${e[1]}\t${e[0]}`);
  return `共 ${entries.length} 种，按出现次数降序：\n` + out.join('\n');
}

function splitTextToLines(text: string): string[] {
  return text.split(/\r\n|\n|\r/);
}

/** 生成指定长度随机十六进制串 */
export function randomHex(length: number): string {
  const n: number = Math.max(1, Math.min(4096, length));
  const bytes: Uint8Array = randomBytes(Math.ceil(n / 2));
  return Array.from(bytes).map((b: number) => b.toString(16).padStart(2, '0')).join('').substring(0, n);
}

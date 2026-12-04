/**
 * 解析候选：双引擎（精准规则 + 通用扫描）统一输出模型。
 * matchType: 'encryptKey'（旧日志格式）| 'deviceKey'（新日志格式 41 位）
 *            | 'mainLogJson'（main log JSON 块）| 'scan'（通用 hex 扫描兜底）
 */
export class AuthKeyCandidate {
  readonly key: string;
  mac: string;
  deviceName: string;
  context: string;
  sourceName: string;
  matchType: string;
  hits: number;
  score: number;

  constructor(key: string, context: string, sourceName: string, score: number,
    matchType: string, mac: string, deviceName: string) {
    this.key = key;
    this.context = context;
    this.sourceName = sourceName;
    this.matchType = matchType;
    this.mac = mac;
    this.deviceName = deviceName;
    this.hits = 1;
    this.score = score;
  }
}

/**
 * 设备型号 → 设备名映射与识别。
 * 映射表来源：《AuthKey机制逆向分析文档.md》§5.1（表盘自定义工具反编译）与真实日志样本。
 */
export class DeviceModelUtil {
  // 型号 code → 中文名（长前缀优先匹配）
  private static readonly MODEL_TABLE: Record<string, string> = {
    'miwear.watch.n67cn': '小米手环9 Pro',
    'miwear.watch.n67': '小米手环9',
    'miwear.watch.p67': '小米手环9 Pro',
    'miwear.watch.n66': '小米手表S3',
    'mijia.watch.n62': '小米手表4',
    'hqbd3.watch.l67': '小米手环7 Pro',
    'lchz.watch.m67': '小米手环8 Pro',
    'hmpace.watch.v7': '小米手环7'
  };

  /** 用日志行/上下文中出现的型号 code 查设备名，未命中返回空串 */
  static getModelName(modelCode: string): string {
    if (modelCode === '') {
      return '';
    }
    const keys: Array<string> = Object.keys(DeviceModelUtil.MODEL_TABLE);
    // 长前缀优先，避免 n67 抢先命中 n67cn
    keys.sort((a: string, b: string): number => b.length - a.length);
    for (let i = 0; i < keys.length; i++) {
      if (modelCode.includes(keys[i])) {
        return DeviceModelUtil.MODEL_TABLE[keys[i]];
      }
    }
    return '';
  }

  /** 从日志行中提取 model='xxx' 并映射设备名 */
  static guessDeviceNameFromLine(line: string): string {
    const pattern: RegExp = /model='([^']+)'/;
    const match: RegExpExecArray | null = pattern.exec(line);
    if (match !== null && match.length > 1) {
      return DeviceModelUtil.getModelName(match[1]);
    }
    return '';
  }

  /** 用蓝牙广播名/用户输入名粗略识别设备（兜底） */
  static detectModel(deviceName: string): string {
    const lower: string = deviceName.toLowerCase();
    if (lower.includes('band 11') || lower.includes('band11')) {
      return '小米手环 11';
    }
    if (lower.includes('band 10') || lower.includes('band10')) {
      return '小米手环 10';
    }
    if (lower.includes('band 9') || lower.includes('band9')) {
      return '小米手环 9';
    }
    if (lower.includes('band 8') || lower.includes('band8')) {
      return '小米手环 8';
    }
    if (lower.includes('watch s3')) {
      return '小米手表S3';
    }
    return deviceName;
  }
}

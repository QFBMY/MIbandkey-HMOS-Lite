import { Log } from '../../common/Log';
import { AuthKeyCandidate, DeviceModelUtil } from '../../data/DeviceModels';
import { AuthKeyLogParser } from './AuthKeyLogParser';

// main log JSON 块的原始结构（JSON.parse 一次性断言后逐字段校验）
interface MainLogDetailRaw {
  mac?: string;
  token?: string;
}

interface MainLogDeviceRaw {
  name?: string;
  detail?: MainLogDetailRaw;
}

interface MainLogDeviceInfoRaw {
  device?: MainLogDeviceRaw;
}

interface MainLogRootRaw {
  deviceInfo?: MainLogDeviceInfoRaw;
}

/**
 * 精准规则引擎（依据《AuthKey机制逆向分析文档.md》）：
 * 1. 旧格式：行含 encryptKey + token + mac + model → 按 "Device" 分段提取 encryptKey=/mac=/model=
 * 2. 新格式：行含 deviceKey: → 提取 41 位串（9 位设备标识 + 32 位密钥，长度硬校验）
 * 3. main log JSON：addDeviceChangeListener 行的下一行以 { 开头 → 拼接 ≤1000 行（遇 20 开头时间戳行止）
 *    → deviceInfo.device.detail.token 为密钥、detail.mac 为 MAC、device.name 为设备名
 * 每个日志文件一个实例，逐行喂入（feedLine），读完后 finish() 冲刷未闭合 JSON 块。
 * 命中基础分 90，MAC/设备名齐全时 100，恒高于智能识别门限（>50）。
 */
export class AuthKeyPreciseParser {
  private static readonly MAX_JSON_LINES: number = 1000;
  private static readonly CONTEXT_MAX_LEN: number = 160;

  private readonly candidates: Map<string, AuthKeyCandidate>;
  private readonly sourceName: string;
  private listenerSeen: boolean = false;
  private jsonCollecting: boolean = false;
  private jsonLines: Array<string> = [];

  constructor(candidates: Map<string, AuthKeyCandidate>, sourceName: string) {
    this.candidates = candidates;
    this.sourceName = sourceName;
  }

  /** 文件读完：尝试解析尚未闭合的 main log JSON 块 */
  finish(): void {
    if (this.jsonCollecting) {
      this.tryParseMainLogJson();
    }
    this.jsonCollecting = false;
    this.jsonLines = [];
    this.listenerSeen = false;
  }

  feedLine(line: string): void {
    if (this.jsonCollecting) {
      if (line.trimStart().startsWith('20') || this.jsonLines.length >= AuthKeyPreciseParser.MAX_JSON_LINES) {
        this.tryParseMainLogJson();
        this.jsonCollecting = false;
        this.jsonLines = [];
        // 命中截止条件的时间戳行继续走下方常规规则
      } else {
        this.jsonLines.push(line);
        return;
      }
    }
    this.parseNewFormatLine(line);
    this.parseOldFormatLine(line);
    if (line.includes('addDeviceChangeListener')) {
      this.listenerSeen = true;
    } else if (this.listenerSeen) {
      this.listenerSeen = false;
      if (line.trimStart().startsWith('{')) {
        this.jsonCollecting = true;
        this.jsonLines = [line];
      }
    }
  }

  /** 新格式：deviceKey: 前缀 + 41 位（9 位设备标识 + 32 位密钥） */
  private parseNewFormatLine(line: string): void {
    if (!line.includes('deviceKey:')) {
      return;
    }
    const pattern: RegExp = /deviceKey:([0-9a-zA-Z:]+)/g;
    let match: RegExpExecArray | null = pattern.exec(line);
    while (match !== null) {
      const deviceKey: string = match[1];
      if (deviceKey.length === 41) {
        const mac: string = deviceKey.substring(0, 9);
        const key: string = deviceKey.substring(9).toLowerCase();
        if (key.length === 32) {
          const context: string = AuthKeyPreciseParser.clip(line);
          const candidate: AuthKeyCandidate = new AuthKeyCandidate(
            key, context, this.sourceName, 95, 'deviceKey', mac, '设备' + mac);
          AuthKeyLogParser.mergeInto(this.candidates, candidate);
        }
      }
      match = pattern.exec(line);
    }
  }

  /** 旧格式：encryptKey= + token + mac + model 同行，按 "Device" 分段 */
  private parseOldFormatLine(line: string): void {
    if (!(line.includes('encryptKey') && line.includes('token')
      && line.includes('mac') && line.includes('model'))) {
      return;
    }
    const segments: Array<string> = line.split('Device');
    for (let i = 0; i < segments.length; i++) {
      const segment: string = segments[i];
      const keyMatch: RegExpExecArray | null = /encryptKey=([0-9a-fA-F]+)/.exec(segment);
      const macMatch: RegExpExecArray | null = /mac=([0-9A-Fa-f:]+)/.exec(segment);
      if (keyMatch === null || macMatch === null) {
        continue;
      }
      let key: string = keyMatch[1];
      if (key.length < 32) {
        continue;
      }
      if (key.length > 32) {
        key = key.substring(key.length - 32);
      }
      const mac: string = macMatch[1];
      const deviceName: string = DeviceModelUtil.guessDeviceNameFromLine(segment);
      let score: number = 90;
      if (mac !== '') {
        score += 5;
      }
      if (deviceName !== '') {
        score += 5;
      }
      const context: string = AuthKeyPreciseParser.clip(segment);
      const candidate: AuthKeyCandidate = new AuthKeyCandidate(
        key, context, this.sourceName, score, 'encryptKey', mac, deviceName);
      AuthKeyLogParser.mergeInto(this.candidates, candidate);
    }
  }

  /** main log JSON 块：deviceInfo.device.detail.token（密钥）+ detail.mac + device.name */
  private tryParseMainLogJson(): void {
    const joined: string = this.jsonLines.join('\n');
    try {
      const parsed: MainLogRootRaw = JSON.parse(joined) as MainLogRootRaw;
      const deviceInfo: MainLogDeviceInfoRaw | undefined = parsed.deviceInfo;
      if (deviceInfo === undefined) {
        return;
      }
      const device: MainLogDeviceRaw | undefined = deviceInfo.device;
      if (device === undefined) {
        return;
      }
      const detail: MainLogDetailRaw | undefined = device.detail;
      if (detail === undefined) {
        return;
      }
      const token: string = typeof detail.token === 'string' ? detail.token : '';
      const mac: string = typeof detail.mac === 'string' ? detail.mac : '';
      const name: string = typeof device.name === 'string' ? device.name : '';
      if (token.length !== 32) {
        return;
      }
      const key: string = token.toLowerCase();
      let score: number = 90;
      if (mac !== '') {
        score += 5;
      }
      if (name !== '') {
        score += 5;
      }
      const context: string = AuthKeyPreciseParser.clip(joined);
      const candidate: AuthKeyCandidate = new AuthKeyCandidate(
        key, context, this.sourceName, score, 'mainLogJson', mac, name);
      AuthKeyLogParser.mergeInto(this.candidates, candidate);
    } catch (err) {
      Log.warn('main log JSON 块解析跳过：' + JSON.stringify(err));
    }
  }

  private static clip(text: string): string {
    return text.replace(/\s+/g, ' ').trim().substring(0, AuthKeyPreciseParser.CONTEXT_MAX_LEN);
  }
}

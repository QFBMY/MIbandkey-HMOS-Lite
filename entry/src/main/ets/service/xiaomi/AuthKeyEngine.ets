import { fileIo as fs } from '@kit.CoreFileKit';
import { util, taskpool } from '@kit.ArkTS';
import { Log } from '../../common/Log';
import { AuthKeyCandidate } from '../../data/DeviceModels';
import { AuthKeyLogParser } from './AuthKeyLogParser';
import { AuthKeyPreciseParser } from './AuthKeyPreciseParser';

/**
 * 单文件解析任务（TaskPool 子线程执行）：
 * 分块读取日志 → 按行喂给精准规则引擎与通用扫描引擎 →
 * 候选序列化为 JSON 字符串返回主线程合并（键值全为 string，避免跨线程类型歧义）。
 * 注意：@Concurrent 任务内不可引用本类静态成员，读取上限/分块常量在此内联。
 */
@Concurrent
function parseLogTask(uri: string): string {
  const maxFileBytes: number = 50 * 1024 * 1024;
  const chunkSize: number = 1024 * 1024;
  const candidates: Map<string, AuthKeyCandidate> = new Map<string, AuthKeyCandidate>();
  let file: fs.File | undefined = undefined;
  try {
    file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
    const decoder: util.TextDecoder = util.TextDecoder.create('utf-8');
    const slash: number = uri.lastIndexOf('/');
    const sourceName: string = slash >= 0 && slash + 1 < uri.length
      ? decodeURIComponent(uri.substring(slash + 1)) : uri;
    const precise: AuthKeyPreciseParser = new AuthKeyPreciseParser(candidates, sourceName);
    const buf: ArrayBuffer = new ArrayBuffer(chunkSize);
    let carry: string = '';
    let total: number = 0;
    while (total < maxFileBytes) {
      const read: number = fs.readSync(file.fd, buf);
      if (read <= 0) {
        break;
      }
      total += read;
      const view: Uint8Array = new Uint8Array(buf, 0, read);
      const text: string = carry + decoder.decodeToString(view);
      const lines: Array<string> = text.split('\n');
      carry = lines.length > 0 ? lines[lines.length - 1] : '';
      for (let i = 0; i < lines.length - 1; i++) {
        precise.feedLine(lines[i]);
        AuthKeyLogParser.parseLine(lines[i], sourceName, candidates);
      }
    }
    if (carry !== '') {
      precise.feedLine(carry);
      AuthKeyLogParser.parseLine(carry, sourceName, candidates);
    }
    precise.finish();
    const records: Array<Record<string, string>> = [];
    candidates.forEach((item: AuthKeyCandidate) => {
      const rec: Record<string, string> = {
        'key': item.key,
        'context': item.context,
        'sourceName': item.sourceName,
        'score': item.score.toString(),
        'matchType': item.matchType,
        'mac': item.mac,
        'deviceName': item.deviceName,
        'hits': item.hits.toString()
      };
      records.push(rec);
    });
    return JSON.stringify(records);
  } finally {
    if (file !== undefined) {
      fs.closeSync(file);
    }
  }
}

/**
 * 双引擎编排器：逐文件把解析下沉 TaskPool 子线程（避免大日志读取+正则扫描阻塞主线程），
 * 主线程仅做结果反序列化与合并去重（AuthKeyLogParser.mergeInto）→ 按置信度降序返回候选列表。
 * 智能识别门限 score > 50：精准命中（≥90）恒满足。
 */
export class AuthKeyEngine {
  static async extractFromUris(uris: Array<string>): Promise<Array<AuthKeyCandidate>> {
    const candidates: Map<string, AuthKeyCandidate> = new Map<string, AuthKeyCandidate>();
    let okCount: number = 0;
    for (let i = 0; i < uris.length; i++) {
      try {
        // taskpool.execute 重载返回 Object，任务实际返回 JSON 字符串（与官方文档示例一致的唯一断言点）
        const json: string = await taskpool.execute(parseLogTask, uris[i]) as string;
        AuthKeyEngine.mergeJson(json, candidates);
        okCount += 1;
      } catch (err) {
        Log.warn('解析日志文件失败：' + uris[i] + ' ' + JSON.stringify(err));
      }
    }
    if (okCount === 0) {
      throw new Error('所有日志文件均解析失败');
    }
    const list: Array<AuthKeyCandidate> = [];
    candidates.forEach((item: AuthKeyCandidate) => {
      list.push(item);
    });
    list.sort((a: AuthKeyCandidate, b: AuthKeyCandidate): number => {
      if (b.score !== a.score) {
        return b.score - a.score;
      }
      return b.hits - a.hits;
    });
    return list;
  }

  /** 反序列化子线程返回的候选 JSON 并合并（逐字段还原，hits 累加语义与同线程解析一致） */
  private static mergeJson(json: string, candidates: Map<string, AuthKeyCandidate>): void {
    const records: Array<Record<string, string>> = JSON.parse(json) as Array<Record<string, string>>;
    if (!Array.isArray(records)) {
      return;
    }
    for (let i = 0; i < records.length; i++) {
      const rec: Record<string, string> = records[i];
      const key: string = typeof rec['key'] === 'string' ? rec['key'] : '';
      if (key.length !== 32) {
        continue;
      }
      const context: string = typeof rec['context'] === 'string' ? rec['context'] : '';
      const sourceName: string = typeof rec['sourceName'] === 'string' ? rec['sourceName'] : '';
      const matchType: string = typeof rec['matchType'] === 'string' ? rec['matchType'] : 'scan';
      const mac: string = typeof rec['mac'] === 'string' ? rec['mac'] : '';
      const deviceName: string = typeof rec['deviceName'] === 'string' ? rec['deviceName'] : '';
      const score: number = AuthKeyEngine.toScore(rec['score']);
      const hits: number = AuthKeyEngine.toHits(rec['hits']);
      const candidate: AuthKeyCandidate =
        new AuthKeyCandidate(key, context, sourceName, score, matchType, mac, deviceName);
      candidate.hits = hits;
      AuthKeyLogParser.mergeInto(candidates, candidate);
    }
  }

  private static toScore(raw: string): number {
    const score: number = Number(raw);
    if (Number.isNaN(score) || score < 0) {
      return 0;
    }
    return Math.min(score, 100);
  }

  private static toHits(raw: string): number {
    const hits: number = Number(raw);
    if (Number.isNaN(hits) || hits < 1) {
      return 1;
    }
    return hits;
  }
}

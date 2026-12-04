import { AuthKeyCandidate } from '../../data/DeviceModels';

/**
 * 通用扫描引擎：对日志行做 32/64 位十六进制串正则扫描 + 上下文打分（auth/key/secret），
 * 作为精准规则引擎（AuthKeyPreciseParser）无命中时的兜底，保证各种日志版本都能提取。
 * 打分规则与上个项目（AstroBand-2）保持一致：auth+50 / key+25 / secret+25。
 */
export class AuthKeyLogParser {
  static parseLine(line: string, sourceName: string, candidates: Map<string, AuthKeyCandidate>): void {
    const pattern: RegExp = /[0-9a-fA-F]{32,}/g;
    let match: RegExpExecArray | null = pattern.exec(line);
    while (match !== null) {
      const run: string = match[0];
      const index: number = match.index;
      if ((run.length === 32 || run.length === 64) && !AuthKeyLogParser.isTrivialRun(run)) {
        const key: string = run.length === 32 ? run.toLowerCase() : run.substring(run.length - 32).toLowerCase();
        const start: number = Math.max(0, index - 60);
        const end: number = Math.min(line.length, index + run.length + 60);
        const context: string = line.substring(start, end).replace(/\s+/g, ' ').trim();
        const score: number = AuthKeyLogParser.scoreContext(context);
        const candidate: AuthKeyCandidate = new AuthKeyCandidate(
          key, context, sourceName, score, 'scan', '', '');
        AuthKeyLogParser.mergeInto(candidates, candidate);
      }
      match = pattern.exec(line);
    }
  }

  /** 合并候选：同 key 去重，hits 累加，保留最高分上下文 */
  static mergeInto(candidates: Map<string, AuthKeyCandidate>, candidate: AuthKeyCandidate): void {
    const existing: AuthKeyCandidate | undefined = candidates.get(candidate.key);
    if (existing === undefined) {
      candidates.set(candidate.key, candidate);
      return;
    }
    existing.hits += candidate.hits;
    if (candidate.score > existing.score) {
      existing.score = candidate.score;
      existing.context = candidate.context;
      existing.sourceName = candidate.sourceName;
      existing.matchType = candidate.matchType;
    }
    if (existing.mac === '' && candidate.mac !== '') {
      existing.mac = candidate.mac;
    }
    if (existing.deviceName === '' && candidate.deviceName !== '') {
      existing.deviceName = candidate.deviceName;
    }
  }

  static scoreContext(context: string): number {
    const lower: string = context.toLowerCase();
    let score: number = 0;
    if (lower.includes('auth')) {
      score += 50;
    }
    if (lower.includes('key')) {
      score += 25;
    }
    if (lower.includes('secret')) {
      score += 25;
    }
    return score;
  }

  static isTrivialRun(run: string): boolean {
    const first: string = run[0];
    for (let i = 1; i < run.length; i++) {
      if (run[i] !== first) {
        return false;
      }
    }
    return true;
  }
}

import { picker } from '@kit.CoreFileKit';

// 单次最多可选择的日志文件数
export const MAX_LOG_SELECT_NUMBER: number = 100;

/**
 * 打开系统文件选择器选取日志文件（开源版唯一入口）。
 * 文件选择器自带临时授权，应用无需申请任何权限。
 */
export function pickLogFiles(context: Context): Promise<Array<string>> {
  const options: picker.DocumentSelectOptions = new picker.DocumentSelectOptions();
  options.maxSelectNumber = MAX_LOG_SELECT_NUMBER;
  const docPicker: picker.DocumentViewPicker = new picker.DocumentViewPicker(context);
  return docPicker.select(options);
}

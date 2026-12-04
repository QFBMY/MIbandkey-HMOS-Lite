import { window } from '@kit.ArkUI';
import { BusinessError, pasteboard } from '@kit.BasicServicesKit';
import { ConfigurationConstant } from '@kit.AbilityKit';
import { Layout } from '../common/Layout';
import { Log } from '../common/Log';
import { AppBar } from '../components/AppBar';
import { EmptyState } from '../components/EmptyState';
import { UiState } from '../viewmodel/UiState';
import { AuthKeyCandidate } from '../data/DeviceModels';
import { AuthKeyEngine } from '../service/xiaomi/AuthKeyEngine';
import { pickLogFiles } from '../service/xiaomi/AuthKeyLogPicker';

/**
 * 开源单页版：选择小米运动健康日志 → 双引擎解析 → 展示结果 → 复制。
 * 无历史存储、无设置、无动效；解析在 TaskPool 子线程完成，结果仅存于内存。
 */
@Entry
@ComponentV2
struct Index {
  navPathStack: NavPathStack = new NavPathStack();
  @Local parsing: boolean = false;
  @Local candidates: Array<AuthKeyCandidate> = [];
  @Local statusText: string = '';
  @Local resultKey: string = '';
  @Local resultDetail: string = '';
  @Local hasParsed: boolean = false;

  private initWindowInsets(): void {
    const context: Context | undefined = this.getUIContext().getHostContext();
    if (context === undefined) {
      Log.error('initWindowInsets failed: no host context');
      return;
    }
    window.getLastWindow(context)
      .then((win: window.Window) => {
        const ui: UiState = UiState.getInstance();
        ui.topInset = this.getUIContext()
          .px2vp(win.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM).topRect.height);
        ui.bottomInset = this.getUIContext()
          .px2vp(win.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR).bottomRect.height);
      })
      .catch((error: BusinessError) => {
        Log.error('initWindowInsets failed: ' + error.message);
      });
  }

  /**
   * UI 侧校准状态栏深浅：读取 Ability onCreate 时缓存的准确颜色模式，
   * 消除冷启动 loadContent 回调中 config 未就绪导致的深浅误判。
   */
  private alignSystemBarColor(): void {
    const cachedMode: number | undefined = AppStorage.get<number>('currentColorMode');
    if (cachedMode === undefined) {
      return;
    }
    const context: Context | undefined = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    window.getLastWindow(context)
      .then((win: window.Window) => {
        win.setWindowSystemBarProperties({
          statusBarContentColor: cachedMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK
            ? '#F1F3F9' : '#1B1F27'
        });
      })
      .catch((error: BusinessError) => {
        Log.error('alignSystemBarColor failed: ' + error.message);
      });
  }

  aboutToAppear(): void {
    this.initWindowInsets();
    this.alignSystemBarColor();
  }

  build() {
    Navigation(this.navPathStack) {
      Stack({ alignContent: Alignment.Top }) {
      Scroll() {
        Column({ space: Layout.spaceMd }) {
          Column({ space: Layout.spaceSm }) {
            Text('提取手环 AuthKey')
              .fontSize($r('app.float.font_display_size'))
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
            Text('从小米运动健康的日志中解析 32 位十六进制密钥，无需账号与联网')
              .fontSize($r('app.float.font_body_sm_size'))
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
          }
          .width('100%')
          .padding({ top: Layout.spaceSm, bottom: Layout.spaceXs })
          .alignItems(HorizontalAlign.Start)

          if (this.resultKey === '' && this.candidates.length === 0 && !this.parsing) {
            if (this.hasParsed) {
              EmptyState({
                emptyTitle: '未找到密钥',
                emptySubtitle: '请确认选择的是 com.mi.health 的 log 日志文件'
              })
            } else {
              EmptyState({
                emptyTitle: '尚未解析',
                emptySubtitle: '选择日志文件后开始提取 AuthKey'
              })
            }
          }

          if (this.resultKey !== '') {
            this.ResultCard()
          }

          Column({ space: Layout.spaceLg }) {
            Text('从小米运动健康日志提取 AuthKey')
              .fontSize($r('app.float.font_body_sm_size'))
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .width('100%')

            Text('前提：手机上的小米运动健康（Mi Fitness）已连接过手环/手表。\n1. 点击「选择日志并解析」，在文件管理器中进入：我的手机 → 兼容应用数据 → Android → data → com.mi.health → files → log\n2. 全选其中的日志文件（优先最新的 XiaomiFit.main.log 及 .bak 备份），点击「完成」\n3. 应用在本地解析并展示提取到的 AuthKey，点击即可复制\n\n仅支持选择 log 目录内的文件。解析全部在本机完成，不上传任何数据。')
              .fontSize($r('app.float.font_caption_size'))
              .fontColor($r('app.color.text_tertiary'))
              .lineHeight(20)
              .width('100%')

            Button(this.parsing ? '解析中…' : '选择日志并解析', { type: ButtonType.Capsule })
              .width('100%')
              .height(44)
              .backgroundColor($r('app.color.accent'))
              .fontColor($r('app.color.on_accent'))
              .fontSize($r('app.float.font_button_size'))
              .fontWeight(FontWeight.Medium)
              .enabled(!this.parsing)
              .onClick(() => {
                this.pickAndParse();
              })

            if (this.statusText !== '') {
              Text(this.statusText)
                .fontSize($r('app.float.font_caption_size'))
                .fontColor($r('app.color.text_secondary'))
                .width('100%')
            }
          }
        .width('100%')
        .padding(Layout.spaceLg)
        .borderRadius(Layout.cardRadius)
        .backgroundColor($r('app.color.bg_card'))
        .alignItems(HorizontalAlign.Start)

        Column({ space: Layout.spaceSm }) {
          Text('注意事项')
            .fontSize($r('app.float.font_body_sm_size'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .width('100%')
          Text('· 提取失败时，请先确认小米运动健康已与手环完成过同步\n' +
            '· 日志会滚动更新，旧密钥可能失效，建议优先选择最新日志\n' +
            '· 密钥属于敏感凭据，请仅用于自己合法拥有的设备\n' +
            '· 连接手环前建议先停止小米运动健康的后台占用\n' +
            '· 本工具仅在用户本人拥有且已合法绑定的设备上使用。提取的 AuthKey 是用户本人账号与设备之间的连接凭据，仅限用户本人用于连接自有设备。使用者不得将密钥用于非本人设备、不得向第三方披露或出售密钥，不得利用本工具从事侵犯他人隐私、破解他人设备或违反小米服务协议的行为\n' +
            '· 日志文件与密钥均涉及敏感信息。导出日志后，请勿将完整日志上传至不明网站或公开分享；提取到的密钥请妥善保管，不要截图发帖或群发')
            .fontSize($r('app.float.font_caption_size'))
            .fontColor($r('app.color.text_tertiary'))
            .lineHeight(20)
            .width('100%')
        }
        .width('100%')
        .padding(Layout.spaceLg)
        .borderRadius(Layout.cardRadius)
        .backgroundColor($r('app.color.bg_card'))
        .alignItems(HorizontalAlign.Start)

        Row({ space: Layout.spaceSm }) {
          Image($r('app.media.ic_info'))
            .width(Layout.iconSizeMd)
            .height(Layout.iconSizeMd)
            .fillColor($r('app.color.accent'))
          Text('帮助')
            .fontSize($r('app.float.font_body_size'))
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          Image($r('app.media.ic_arrow_back'))
            .width(Layout.iconSizeSm)
            .height(Layout.iconSizeSm)
            .fillColor($r('app.color.text_tertiary'))
            .rotate({ angle: 180 })
        }
        .width('100%')
        .padding(Layout.spaceLg)
        .borderRadius(Layout.cardRadius)
        .backgroundColor($r('app.color.bg_card'))
        .alignItems(VerticalAlign.Center)
        .onClick(() => {
          this.navPathStack.pushPathByName('helpPage', '');
        })

          ForEach(this.candidates, (item: AuthKeyCandidate) => {
            Column({ space: 4 }) {
              Row({ space: Layout.spaceSm }) {
                Text(this.maskKey(item.key))
                  .fontSize($r('app.float.font_body_sm_size'))
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('app.color.text_primary'))
                if (item.score > 0) {
                  Text('置信 ' + item.score)
                    .fontSize($r('app.float.font_caption_size'))
                    .fontColor($r('app.color.on_accent'))
                    .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                    .borderRadius(8)
                    .backgroundColor($r('app.color.accent'))
                }
                Blank()
                Text('出现 ' + item.hits + ' 次')
                  .fontSize($r('app.float.font_caption_size'))
                  .fontColor($r('app.color.text_tertiary'))
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)

              if (item.deviceName !== '' || item.mac !== '') {
                Text((item.deviceName !== '' ? item.deviceName : '') +
                  (item.deviceName !== '' && item.mac !== '' ? ' · ' : '') +
                  (item.mac !== '' ? item.mac : ''))
                  .fontSize($r('app.float.font_caption_size'))
                  .fontColor($r('app.color.text_secondary'))
                  .width('100%')
              }

              Text(item.context)
                .fontSize($r('app.float.font_caption_size'))
                .fontColor($r('app.color.text_tertiary'))
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .width('100%')

              Text('来自 ' + item.sourceName + ' · ' + this.matchTypeLabel(item.matchType))
                .fontSize($r('app.float.font_caption_size'))
                .fontColor($r('app.color.text_tertiary'))
                .width('100%')
            }
            .width('100%')
            .padding(Layout.spaceMd)
            .borderRadius(Layout.buttonRadius)
            .backgroundColor($r('app.color.bg_card_deep'))
            .alignItems(HorizontalAlign.Start)
            .onClick(() => {
              this.showResult(item, false);
            })
          }, (item: AuthKeyCandidate) => item.key + item.score.toString())

          Row({ space: Layout.spaceSm }) {
            Image($r('app.media.ic_list'))
              .width(Layout.iconSizeMd)
              .height(Layout.iconSizeMd)
              .fillColor($r('app.color.accent'))
            Text('关于')
              .fontSize($r('app.float.font_body_size'))
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            Image($r('app.media.ic_arrow_back'))
              .width(Layout.iconSizeSm)
              .height(Layout.iconSizeSm)
              .fillColor($r('app.color.text_tertiary'))
              .rotate({ angle: 180 })
          }
          .width('100%')
          .padding(Layout.spaceLg)
          .borderRadius(Layout.cardRadius)
          .backgroundColor($r('app.color.bg_card'))
          .alignItems(VerticalAlign.Center)
          .onClick(() => {
            this.navPathStack.pushPathByName('aboutPage', '');
          })

          Text('本工具仅用于提取用户自己设备的密钥，请勿用于他人设备。\n解析算法参考小米运动健康日志格式分析与社区逆向研究，仅作学习交流用途。')
            .fontSize($r('app.float.font_caption_size'))
            .fontColor($r('app.color.text_tertiary'))
            .lineHeight(18)
            .textAlign(TextAlign.Center)
            .width('100%')
            .padding({ top: Layout.spaceSm, bottom: Layout.spaceSm })
        }
        .width('100%')
        .padding({
          left: Layout.pagePaddingH,
          right: Layout.pagePaddingH,
          top: Layout.contentTopPadding(UiState.getInstance().topInset),
          bottom: Layout.contentBottomPadding(UiState.getInstance().bottomInset)
        })
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)

      AppBar({
        appBarTitle: 'MiBandkey-Lite'
      })
    }
    .width('100%')
    .height('100%')
    }
    .hideTitleBar(true)
    .mode(NavigationMode.Stack)
    .backgroundColor($r('app.color.bg_page'))
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }

  @Builder
  ResultCard() {
    Column({ space: Layout.spaceSm }) {
      Row({ space: Layout.spaceSm }) {
        Text('已提取密钥')
          .fontSize($r('app.float.font_body_sm_size'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
        Blank()
        Text('复制')
          .fontSize($r('app.float.font_caption_size'))
          .fontColor($r('app.color.accent'))
          .padding({ left: Layout.spaceMd, right: Layout.spaceMd, top: 4, bottom: 4 })
          .borderRadius(12)
          .backgroundColor($r('app.color.accent_container'))
          .onClick(() => {
            this.copyText(this.resultKey, '密钥已复制');
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(this.resultKey)
        .fontSize($r('app.float.font_body_size'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .letterSpacing(1)
        .copyOption(CopyOptions.LocalDevice)
        .width('100%')

      if (this.resultDetail !== '') {
        Text(this.resultDetail)
          .fontSize($r('app.float.font_caption_size'))
          .fontColor($r('app.color.text_tertiary'))
          .width('100%')
      }
    }
    .width('100%')
    .padding(Layout.spaceLg)
    .borderRadius(Layout.cardRadius)
    .backgroundColor($r('app.color.bg_card'))
    .alignItems(HorizontalAlign.Start)
  }

  private matchTypeLabel(matchType: string): string {
    if (matchType === 'encryptKey') {
      return '旧日志格式';
    }
    if (matchType === 'deviceKey') {
      return '新日志格式';
    }
    if (matchType === 'mainLogJson') {
      return 'main log JSON';
    }
    return '通用扫描';
  }

  private showToast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private copyText(text: string, toast: string): void {
    const data: pasteboard.PasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
    pasteboard.getSystemPasteboard().setData(data)
      .then(() => {
        this.showToast(toast);
      })
      .catch(() => {
        this.showToast('复制失败');
      });
  }

  private async pickAndParse(): Promise<void> {
    if (this.parsing) {
      return;
    }
    const context: Context | undefined = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.statusText = '无法获取上下文，请重试';
      return;
    }
    let pickedUris: Array<string> = [];
    try {
      pickedUris = await pickLogFiles(context);
    } catch (err) {
      Log.warn('选择日志文件取消或失败：' + JSON.stringify(err));
      this.statusText = '未选择日志文件';
      return;
    }
    if (pickedUris.length === 0) {
      this.statusText = '未选择日志文件';
      return;
    }
    try {
      this.parsing = true;
      this.candidates = [];
      this.resultKey = '';
      const found: Array<AuthKeyCandidate> = await AuthKeyEngine.extractFromUris(pickedUris);
      this.parsing = false;
      this.hasParsed = true;
      if (found.length === 0) {
        this.statusText = '未在日志中找到密钥，请确认选择的是 com.mi.health 的 log 日志文件';
        return;
      }
      if (found.length === 1) {
        this.showResult(found[0], false);
        return;
      }
      if (found[0].score > 50) {
        this.showResult(found[0], true);
        return;
      }
      this.candidates = found;
      this.statusText = '找到 ' + found.length + ' 个候选密钥，请点击正确的一项';
    } catch (err) {
      this.parsing = false;
      Log.error('日志解析失败：' + JSON.stringify(err));
      this.statusText = '日志解析失败，请重试';
    }
  }

  private showResult(item: AuthKeyCandidate, fromSmartPick: boolean): void {
    this.candidates = [];
    if (item.key.length !== 32) {
      this.statusText = '该候选为 ' + item.key.length + ' 位，不符合 AuthKey 长度，请人工确认';
      return;
    }
    let detail: string = '';
    if (item.deviceName !== '') {
      detail += item.deviceName;
    }
    if (item.mac !== '') {
      detail += (detail !== '' ? ' · ' : '') + item.mac;
    }
    if (item.score > 0) {
      detail += (detail !== '' ? ' · ' : '') + '置信 ' + item.score;
    }
    this.resultKey = item.key;
    this.resultDetail = detail;
    this.statusText = fromSmartPick ? '智能识别最高置信度密钥（置信 ' + item.score + '）' : '已提取密钥';
    this.showToast(this.statusText);
  }

  private maskKey(key: string): string {
    if (key.length <= 8) {
      return key;
    }
    return key.substring(0, 4) + '****' + key.substring(key.length - 4);
  }
}

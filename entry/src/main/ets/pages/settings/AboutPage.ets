import { bundleManager, common, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Layout } from '../../common/Layout';
import { Log } from '../../common/Log';
import { AppBar } from '../../components/AppBar';
import { UiState } from '../../viewmodel/UiState';

/**
 * 关于页（二级页面，路由 aboutPage）：
 * 软件名称/版本、应用介绍、软件信息（名称/版本号/包名）、声明、合规声明与致谢。
 * 适配开源单页版：仅日志提取，无密钥库与手动输入。
 */
@ComponentV2
export struct AboutPage {
  navPathStack: NavPathStack = new NavPathStack();
  @Local versionName: string = '';
  @Local versionCode: number = 0;
  @Local bundleName: string = '';

  aboutToAppear(): void {
    try {
      const info: bundleManager.BundleInfo =
        bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
      this.versionName = info.versionName;
      this.versionCode = info.versionCode;
      this.bundleName = info.name;
    } catch (err) {
      Log.warn('读取版本信息失败：' + JSON.stringify(err));
    }
  }

  @Builder
  infoRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize($r('app.float.font_body_sm_size'))
        .fontColor($r('app.color.text_secondary'))
      Blank()
      Text(value)
        .fontSize($r('app.float.font_body_sm_size'))
        .fontColor($r('app.color.text_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .constraintSize({ maxWidth: '60%' })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  /** 拉起浏览器打开 GitHub 主页 */
  private openGitHub(): void {
    const ctx: Context | undefined = this.getUIContext().getHostContext();
    if (ctx === undefined) {
      return;
    }
    const want: Want = {
      action: 'ohos.want.action.viewData',
      entities: ['entity.system.browsable'],
      uri: 'https://github.com/QFBMY',
      parameters: {
        'ohos.ability.params.showDefaultPicker': true
      }
    };
    const abilityCtx: common.UIAbilityContext = ctx as common.UIAbilityContext;
    abilityCtx.startAbility(want)
      .catch((error: BusinessError) => {
        Log.error('打开 GitHub 主页失败：' + error.message);
        this.getUIContext().getPromptAction().showToast({ message: '打开链接失败' });
      });
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.Top }) {
        Scroll() {
          Column({ space: Layout.spaceMd }) {
            Column({ space: Layout.spaceMd }) {
              Column() {
                Image($r('app.media.ic_key'))
                  .width(48)
                  .height(48)
                  .fillColor($r('app.color.accent'))
              }
              .width(88)
              .height(88)
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
              .borderRadius(Layout.cardRadius)
              .backgroundColor($r('app.color.accent_container'))

              Text('MiBandkey-Lite')
                .fontSize($r('app.float.font_display_size'))
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_primary'))

              Text('v' + this.versionName)
                .fontSize($r('app.float.font_body_sm_size'))
                .fontColor($r('app.color.text_tertiary'))
            }
            .width('100%')
            .padding({ top: Layout.spaceXl, bottom: Layout.spaceMd })
            .justifyContent(FlexAlign.Center)

            Column({ space: Layout.spaceMd }) {
              Text('小米手环认证密钥提取工具（开源版）。从小米运动健康日志中提取手环配对密钥，' +
                '解析全部在本地完成，不上传任何数据，结果仅展示与复制，不做存储。')
                .fontSize($r('app.float.font_body_sm_size'))
                .fontColor($r('app.color.text_secondary'))
                .lineHeight(22)
                .width('100%')
            }
            .width('100%')
            .padding(Layout.spaceLg)
            .borderRadius(Layout.cardRadius)
            .backgroundColor($r('app.color.bg_card'))
            .alignItems(HorizontalAlign.Start)

            Column({ space: Layout.spaceMd }) {
              this.infoRow('应用名称', 'MiBandkey-Lite')
              Divider()
                .color($r('app.color.divider'))
              this.infoRow('版本号', 'v' + this.versionName + ' (' + this.versionCode + ')')
              Divider()
                .color($r('app.color.divider'))
              this.infoRow('包名', this.bundleName)
            }
            .width('100%')
            .padding(Layout.spaceLg)
            .borderRadius(Layout.cardRadius)
            .backgroundColor($r('app.color.bg_card'))
            .alignItems(HorizontalAlign.Start)

            Row({ space: Layout.spaceSm }) {
              Column({ space: 2 }) {
                Text('GitHub 主页')
                  .fontSize($r('app.float.font_body_sm_size'))
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('app.color.text_primary'))
                Text('github.com/QFBMY')
                  .fontSize($r('app.float.font_caption_size'))
                  .fontColor($r('app.color.accent'))
              }
              .alignItems(HorizontalAlign.Start)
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
              this.openGitHub();
            })

            Column({ space: Layout.spaceSm }) {
              Text('声明')
                .fontSize($r('app.float.font_body_sm_size'))
                .fontWeight(FontWeight.Medium)
                .fontColor($r('app.color.text_primary'))
                .width('100%')
              Text('本应用仅供学习和个人设备管理使用，与小米公司无关。' +
                '「小米」、「小米手环」及相关商标归小米公司所有。' +
                '请妥善保管你的认证密钥，避免泄露给他人。')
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

            Column({ space: Layout.spaceSm }) {
              Text('合规声明')
                .fontSize($r('app.float.font_body_sm_size'))
                .fontWeight(FontWeight.Medium)
                .fontColor($r('app.color.text_primary'))
                .width('100%')
              Text('AuthKey 属于设备厂商的授权凭据。本应用仅用于解析你自己合法拥有设备的日志、' +
                '进行协议互操作与技术学习，请遵守相关厂商服务条款与当地法律。' +
                '请勿用于绕过授权、批量抓取或分发他人密钥。')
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

            Column({ space: Layout.spaceSm }) {
              Text('致谢')
                .fontSize($r('app.float.font_body_sm_size'))
                .fontWeight(FontWeight.Medium)
                .fontColor($r('app.color.text_primary'))
                .width('100%')
              Text('本项目的协议实现参考了相关公开项目的公开文档与协议说明，仅作只读学习参考；' +
                '本项目不包含对任何第三方软件安装包、二进制文件或私有接口的复制、分发或调用。')
                .fontSize($r('app.float.font_caption_size'))
                .fontColor($r('app.color.text_tertiary'))
                .lineHeight(20)
                .width('100%')
              Text('致谢 Suiteki 的作者 Sky233。Suiteki 是以 MIT License 发布的开源项目' +
                '（Copyright © 2022 Sky233ml），项目地址：https://github.com/sky130/Suiteki。' +
                '本项目在 AuthKey 相关协议的理解上参考了该开源类库的公开实现。')
                .fontSize($r('app.float.font_caption_size'))
                .fontColor($r('app.color.text_tertiary'))
                .lineHeight(20)
                .width('100%')
              Text('致谢「表盘自定义工具」的作者/维护者（米坛社区 / GiveMeFive 等）。' +
                '该工具为本项目提供了协议行为层面的参考。经核查，未发现该工具的官方开源代码仓库，' +
                '因此本项目未使用其源代码，仅将其作为公开可获取的工具产品作只读学习参考。' +
                '本项目与「表盘自定义工具」的开发者/维护方无隶属或授权关系，相关名称与商标归其各自权利人所有。')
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
          }
          .width('100%')
          .padding({
            left: Layout.pagePaddingH,
            right: Layout.pagePaddingH,
            top: Layout.contentTopPadding(UiState.getInstance().topInset),
            bottom: Layout.spaceXl
          })
        }
        .width('100%')
        .height('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .align(Alignment.Top)

        AppBar({
          appBarTitle: '关于',
          showBack: true,
          onBack: () => {
            this.navPathStack.pop();
          }
        })
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.bg_page'))
    .onReady((context: NavDestinationContext) => {
      this.navPathStack = context.pathStack;
    })
  }
}

@Builder
export function aboutPageBuilder() {
  AboutPage()
}

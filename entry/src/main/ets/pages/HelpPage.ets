import { Layout } from '../common/Layout';
import { AppBar } from '../components/AppBar';
import { UiState } from '../viewmodel/UiState';

/**
 * 帮助页（二级页面，路由 helpPage）：使用说明、提取方法、故障排查与常见问题。
 * 适配开源单页版：无密钥库、无手动输入，结果仅展示于主页。
 */
@ComponentV2
export struct HelpPage {
  navPathStack: NavPathStack = new NavPathStack();

  @Builder
  sectionTitle(title: string) {
    Text(title)
      .fontSize($r('app.float.font_body_sm_size'))
      .fontWeight(FontWeight.Medium)
      .fontColor($r('app.color.text_primary'))
      .width('100%')
  }

  @Builder
  bodyText(content: string) {
    Text(content)
      .fontSize($r('app.float.font_caption_size'))
      .fontColor($r('app.color.text_secondary'))
      .lineHeight(20)
      .width('100%')
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.Top }) {
        Scroll() {
          Column({ space: Layout.spaceMd }) {
            Column({ space: Layout.spaceSm }) {
              Text('使用帮助')
                .fontSize($r('app.float.font_display_size'))
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_primary'))
                .width('100%')
              Text('了解如何提取小米手环认证密钥')
                .fontSize($r('app.float.font_body_sm_size'))
                .fontColor($r('app.color.text_secondary'))
                .width('100%')
            }
            .width('100%')
            .padding({ top: Layout.spaceSm, bottom: Layout.spaceXs })
            .alignItems(HorizontalAlign.Start)

            Column({ space: Layout.spaceMd }) {
              this.sectionTitle('这是什么应用？')
              this.bodyText('小米手环等设备在与手机配对时会使用一份「认证密钥」（32 位十六进制字符）进行加密通信。' +
                '本应用帮助你从小米运动健康的日志中提取这份密钥，便于将手环连接到其他设备或第三方应用。')
            }
            .width('100%')
            .padding(Layout.spaceLg)
            .borderRadius(Layout.cardRadius)
            .backgroundColor($r('app.color.bg_card'))
            .alignItems(HorizontalAlign.Start)

            Column({ space: Layout.spaceMd }) {
              this.sectionTitle('如何提取密钥？')
              this.bodyText('1. 确保手机上的小米运动健康（Mi Fitness）已连接过手环并完成过同步；')
              this.bodyText('2. 回到本应用主页，点击「选择日志并解析」；')
              this.bodyText('3. 在文件管理器中进入：我的手机 → 兼容应用数据 → Android → data → com.mi.health → files → log，' +
                '全选其中的日志文件（优先最新的 XiaomiFit.main.log 及 .bak 备份），点击「完成」；')
              this.bodyText('4. 应用会在本地解析日志并展示提取到的 AuthKey，点击即可复制。')
            }
            .width('100%')
            .padding(Layout.spaceLg)
            .borderRadius(Layout.cardRadius)
            .backgroundColor($r('app.color.bg_card'))
            .alignItems(HorizontalAlign.Start)

            Column({ space: Layout.spaceMd }) {
              this.sectionTitle('提取不到密钥怎么办？')
              this.bodyText('· 确认小米运动健康已安装且手环已完成配对；')
              this.bodyText('· 先在小米运动健康中断开再重连一次手环，让日志记录新的配对过程；')
              this.bodyText('· 优先选择最新的日志文件，旧日志中的密钥可能已失效；')
              this.bodyText('· 确认选择的是 log 目录内的日志文件，而不是其他目录的文件。')
            }
            .width('100%')
            .padding(Layout.spaceLg)
            .borderRadius(Layout.cardRadius)
            .backgroundColor($r('app.color.bg_card'))
            .alignItems(HorizontalAlign.Start)

            Column({ space: Layout.spaceMd }) {
              this.sectionTitle('常见问题')
              this.bodyText('问：密钥和账号密码是一回事吗？\n' +
                '答：不是。密钥是设备配对时生成的 32 位十六进制字符串，与小米账号密码无关。')
              this.bodyText('问：提取密钥会泄露我的隐私吗？\n' +
                '答：全部解析过程均在本地完成，结果只展示在本机页面，不会上传到任何服务器。')
              this.bodyText('问：更换手机后密钥还能用吗？\n' +
                '答：可以。在新设备上输入同样的密钥即可完成配对，无需重新解绑。')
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
          appBarTitle: '帮助',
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
export function helpPageBuilder() {
  HelpPage()
}

import { Layout } from '../common/Layout';
import { UiState } from '../viewmodel/UiState';

/** 顶部模糊沉浸栏：静态标题或带返回按钮（二级页面） */
@ComponentV2
export struct AppBar {
  @Param appBarTitle: string = '';
  @Param showBack: boolean = false;
  @Event onBack: () => void = () => {};

  build() {
    Row() {
      if (this.showBack) {
        Column() {
          Image($r('app.media.ic_arrow_back'))
            .width(Layout.iconSizeMd)
            .height(Layout.iconSizeMd)
            .fillColor($r('app.color.text_primary'))
            .accessibilityText('返回')
        }
        .width(Layout.backHotZone)
        .height(Layout.backHotZone)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .margin({ left: -Layout.spaceMd })
        .onClick(() => {
          this.onBack();
        })
      }

      Text(this.appBarTitle)
        .fontSize($r('app.float.font_title_size'))
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
    }
    .width('100%')
    .constraintSize({ minHeight: Layout.appBarHeight })
    .padding({
      top: UiState.getInstance().topInset,
      left: Layout.pagePaddingH,
      right: Layout.pagePaddingH,
      bottom: Layout.spaceXs
    })
    .alignItems(VerticalAlign.Center)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
    .backgroundBlurStyle(BlurStyle.Thin)
    .backgroundColor($r('app.color.bar_bg'))
    .borderRadius({ bottomLeft: Layout.cardRadius, bottomRight: Layout.cardRadius })
  }
}

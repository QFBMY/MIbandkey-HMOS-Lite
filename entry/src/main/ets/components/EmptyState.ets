import { Layout } from '../common/Layout';

@ComponentV2
export struct EmptyState {
  @Param emptyIcon: Resource = $r('app.media.ic_key');
  @Param emptyTitle: string = '暂无内容';
  @Param emptySubtitle: string = '';

  build() {
    Column({ space: Layout.spaceSm }) {
      Column() {
        Image(this.emptyIcon)
          .width(Layout.emptyIconSize)
          .height(Layout.emptyIconSize)
          .fillColor($r('app.color.icon_tertiary'))
      }
      .width(Layout.emptyIconBoxSize)
      .height(Layout.emptyIconBoxSize)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .borderRadius(Layout.emptyIconBoxSize / 2)
      .backgroundColor($r('app.color.accent_container'))

      Text(this.emptyTitle)
        .fontSize($r('app.float.font_body_sm_size'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_secondary'))

      if (this.emptySubtitle !== '') {
        Text(this.emptySubtitle)
          .fontSize($r('app.float.font_caption_size'))
          .fontColor($r('app.color.text_tertiary'))
          .textAlign(TextAlign.Center)
      }
    }
    .width('100%')
    .padding({ top: Layout.spaceXl, bottom: Layout.spaceXl })
    .alignItems(HorizontalAlign.Center)
  }
}

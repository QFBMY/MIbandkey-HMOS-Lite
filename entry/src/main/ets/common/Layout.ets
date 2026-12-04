export class Layout {
  static readonly pagePaddingH: number = 16;
  static readonly spaceXs: number = 4;
  static readonly spaceSm: number = 8;
  static readonly spaceMd: number = 12;
  static readonly spaceLg: number = 16;
  static readonly spaceXl: number = 24;
  static readonly cardRadius: number = 16;
  static readonly buttonRadius: number = 12;
  static readonly appBarHeight: number = 56;
  static readonly minTouchTarget: number = 32;
  static readonly backHotZone: number = 44;
  static readonly iconSizeSm: number = 16;
  static readonly iconSizeMd: number = 20;
  static readonly iconSizeLg: number = 24;
  static readonly emptyIconSize: number = 32;
  static readonly emptyIconBoxSize: number = 72;

  static contentTopPadding(topInset: number): number {
    return topInset + Layout.appBarHeight + Layout.spaceMd;
  }

  static contentBottomPadding(bottomInset: number): number {
    return bottomInset + Layout.spaceMd;
  }
}

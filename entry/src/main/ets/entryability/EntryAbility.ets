import { AbilityConstant, Configuration, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';

const DOMAIN: number = 0x0300;
const TAG: string = 'MIbandkeyOpen';

export default class EntryAbility extends UIAbility {
  private windowStageRef: window.WindowStage | null = null;

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
      // onCreate 时 config 已就绪，缓存颜色模式供页面侧校准状态栏深浅
      // （loadContent 回调中读取可能存在时序竞争）
      AppStorage.setOrCreate('currentColorMode', this.context.config.colorMode);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onWindowStageCreate');
    this.windowStageRef = windowStage;

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, '%{public}s', 'Succeeded in loading the content.');
      this.applySystemBarStyle();
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onWindowStageDestroy');
    this.windowStageRef = null;
  }

  onForeground(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onForeground');
    // 冷启动时 loadContent 回调中 config 可能未就绪导致深浅误判，前台时重校一次
    this.applySystemBarStyle();
  }

  onBackground(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onBackground');
  }

  onConfigurationUpdate(newConfig: Configuration): void {
    // 同步缓存的颜色模式并按新深浅校准状态栏
    AppStorage.setOrCreate('currentColorMode', newConfig.colorMode);
    this.applySystemBarStyle();
  }

  private isDarkMode(): boolean {
    // 优先读取缓存的准确颜色模式（onCreate/onConfigurationUpdate 维护），
    // 避免 loadContent 回调等时序下 this.context.config 滞后导致深浅误判
    const cachedMode: number | undefined = AppStorage.get<number>('currentColorMode');
    if (cachedMode !== undefined) {
      return cachedMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    }
    try {
      return this.context.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'read colorMode failed: %{public}s', JSON.stringify(err));
      return false;
    }
  }

  private applySystemBarStyle(): void {
    if (this.windowStageRef === null) {
      return;
    }
    try {
      const win: window.Window = this.windowStageRef.getMainWindowSync();
      win.setWindowSystemBarProperties({
        statusBarContentColor: this.isDarkMode() ? '#F1F3F9' : '#1B1F27'
      });
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'setWindowSystemBarProperties failed: %{public}s', JSON.stringify(err));
    }
  }
}

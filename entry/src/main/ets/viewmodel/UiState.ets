@ObservedV2
export class UiState {
  private static instance: UiState | null = null;

  @Trace topInset: number = 0;
  @Trace bottomInset: number = 0;

  static getInstance(): UiState {
    if (UiState.instance === null) {
      UiState.instance = new UiState();
    }
    return UiState.instance;
  }
}

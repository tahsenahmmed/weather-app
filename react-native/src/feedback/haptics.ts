import * as Haptics from 'expo-haptics';

let lastSelectionAt = 0;

export function selectionHaptic(): void {
  const now = Date.now();
  if (now - lastSelectionAt < 55) return;
  lastSelectionAt = now;
  void Haptics.selectionAsync().catch(() => undefined);
}

export function lightImpactHaptic(): void {
  void Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light).catch(() => undefined);
}

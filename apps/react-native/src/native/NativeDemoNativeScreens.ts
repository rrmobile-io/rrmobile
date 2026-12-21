// Catalog rows PLC-09 and NAV-21: a Turbo Module of the app's own that opens native screens,
// written in Kotlin and Swift. Each promise settles when its screen closes.
import type { TurboModule } from 'react-native';
import { TurboModuleRegistry } from 'react-native';

export type ClosedScreen = {
  /** What closed the screen: its Close button, the back button, or a swipe down. */
  closedBy: string;
  /** Taps on the screen's native counter (NAV-21), or 0. */
  taps: number;
};

export interface Spec extends TurboModule {
  /** NAV-21: a native screen React Native does not own. */
  openSecondScreen(): Promise<ClosedScreen>;
  /** PLC-09: a native screen with a second React Native root inside it. */
  openEmbeddingScreen(): Promise<ClosedScreen>;
}

export default TurboModuleRegistry.getEnforcing<Spec>('DemoNativeScreens');

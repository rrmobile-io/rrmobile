import type { NativeStackScreenProps } from '@react-navigation/native-stack';

// The screens of the root stack. The shop is a flow of its own, inside the Shop screen.
export type RootStackParamList = {
  Home: undefined;
  Catalog: undefined;
  CatalogSection: { code: string; row?: string };
  CatalogDemo: { id: string };
  Shop: undefined;
  Settings: undefined;
};

export type RootScreenProps<Name extends keyof RootStackParamList> =
  NativeStackScreenProps<RootStackParamList, Name>;

declare global {
  namespace ReactNavigation {
    interface RootParamList extends RootStackParamList {}
  }
}

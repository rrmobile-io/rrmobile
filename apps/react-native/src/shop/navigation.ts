import { useMemo } from 'react';
import {
  NavigationProp,
  NavigatorScreenParams,
  ParamListBase,
  StackActions,
  useNavigation,
} from '@react-navigation/native';
import type { NativeStackScreenProps } from '@react-navigation/native-stack';
import { useShopStore } from './data/shopState';

// The shop's navigators. A native stack holds the login screens ("Auth") and the tabs ("Tabs");
// entering the shop replaces the first with the second, as the other apps do. Each of the four
// tabs has a native stack of its own, and any of them can push the screens the tabs share.

export type AuthParamList = {
  Login: undefined;
  SignUp: { birthDate?: string } | undefined;
  ForgotPassword: undefined;
  /** iOS only: the date of birth on a calendar, in a native form sheet. */
  BirthDate: { current?: string } | undefined;
};

/** The screens of a tab's stack: its first screen, and the ones every tab can push. */
export type TabStackParamList = {
  Home: undefined;
  Search: undefined;
  Bag: undefined;
  Profile: undefined;
  /** All products when categoryId is missing. */
  Listing: { categoryId?: string } | undefined;
  /**
   * `from` names the photo the user tapped, such as "home-grid". The photo grows from there
   * into the details screen, and each place a product appears needs its own name.
   */
  Details: { number: number; from?: string };
  PhotoSearch: undefined;
  Checkout: undefined;
  /** `choosing` is true when the checkout asks for a pick-up store. */
  StoreLocator: { choosing?: boolean } | undefined;
  SizeGuide: undefined;
};

export type ShopTab = 'HomeTab' | 'SearchTab' | 'BagTab' | 'ProfileTab';

export type TabsParamList = {
  [Tab in ShopTab]: NavigatorScreenParams<TabStackParamList> | undefined;
};

export type ShopRootParamList = {
  Auth: NavigatorScreenParams<AuthParamList> | undefined;
  Tabs: NavigatorScreenParams<TabsParamList> | undefined;
};

export type AuthScreenProps<Name extends keyof AuthParamList> =
  NativeStackScreenProps<AuthParamList, Name>;

export type TabScreenProps<Name extends keyof TabStackParamList> =
  NativeStackScreenProps<TabStackParamList, Name>;

/** The first screen of each tab. */
export const tabRoots: Record<ShopTab, keyof TabStackParamList> = {
  HomeTab: 'Home',
  SearchTab: 'Search',
  BagTab: 'Bag',
  ProfileTab: 'Profile',
};

type AnyNavigation = NavigationProp<ParamListBase>;

/** The navigator, from this one up, that has a route with this name. */
function navigatorWith(
  navigation: AnyNavigation,
  routeName: string,
): AnyNavigation | undefined {
  let current: AnyNavigation | undefined = navigation;
  while (current) {
    if (current.getState()?.routeNames.includes(routeName)) {
      return current;
    }
    current = current.getParent();
  }
  return undefined;
}

/**
 * Moves around the shop from any of its screens: in and out of the login screens, between
 * the tabs, back to the app's home screen, and to the settings panel.
 */
export function useShopFlow() {
  const navigation = useNavigation<AnyNavigation>();
  const store = useShopStore();
  return useMemo(
    () => ({
      /** Leaves the login screens for the shop's home tab. */
      enter(signedIn: boolean) {
        store.setSignedIn(signedIn);
        navigatorWith(navigation, 'Tabs')?.reset({
          index: 0,
          routes: [{ name: 'Tabs' }],
        });
      },
      /** Back to the login screens, with every tab as it was at the start. */
      leave() {
        navigatorWith(navigation, 'Auth')?.reset({
          index: 0,
          routes: [{ name: 'Auth' }],
        });
      },
      /** Shows a tab; with `reset`, at its first screen. */
      showTab(tab: ShopTab, reset = false) {
        navigatorWith(navigation, tab)?.navigate(
          tab,
          reset ? { screen: tabRoots[tab], pop: true } : undefined,
        );
      },
      /** Leaves the shop for the app's home screen. */
      leaveShop() {
        navigatorWith(navigation, 'Shop')?.dispatch(StackActions.popTo('Home'));
      },
      openSettings() {
        navigatorWith(navigation, 'Settings')?.navigate('Settings');
      },
    }),
    [navigation, store],
  );
}

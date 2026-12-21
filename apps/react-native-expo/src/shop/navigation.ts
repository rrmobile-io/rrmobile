import { useMemo } from 'react';
import { useNavigation, Href, router, useSegments } from 'expo-router';
import { NavigationProp, ParamListBase } from 'expo-router/react-navigation';
import { useShopStore } from './data/shopState';

// The shop's routes, in src/app/shop. A stack holds the login screens, the group "(auth)", and
// the tabs, "(tabs)"; entering the shop replaces the first with the second, as the other apps
// do. Each of the four tabs is a group with a stack of its own, (home), (search), (bag) and
// (profile). The product's details and the size guide are shared routes, in the group
// (home,search,bag,profile), so every tab can push them onto its own stack; the other screens
// belong to the tab that opens them.

export type ShopTab = 'home' | 'search' | 'bag' | 'profile';

const shopTabs: ShopTab[] = ['home', 'search', 'bag', 'profile'];

/** The first screen of each tab is named after the tab. */
export function tabRoot(tab: ShopTab): string {
  return tab;
}

/** The tab a screen is in, from its route's segments, such as "(search)". */
function tabOf(segments: string[]): ShopTab {
  for (const segment of segments) {
    const name = segment.replace(/^\((.*)\)$/, '$1');
    if (shopTabs.includes(name as ShopTab)) {
      return name as ShopTab;
    }
  }
  return 'home';
}

/** A route in a tab's group, such as "/shop/(tabs)/(search)/details/[number]". */
function inTab(tab: ShopTab, path: string, params?: Record<string, string>) {
  return { pathname: `/shop/(tabs)/(${tab})/${path}`, params } as Href;
}

/**
 * Opens the shop's screens from any of its screens. A shared screen, the details or the size
 * guide, is pushed onto the stack of the tab the user is in.
 */
export function useShopRoutes() {
  const tab = tabOf(useSegments());
  return useMemo(
    () => ({
      details(number: number, from?: string) {
        const params: Record<string, string> = { number: String(number) };
        if (from) {
          params.from = from;
        }
        router.push(inTab(tab, 'details/[number]', params));
      },
      sizeGuide() {
        router.push(inTab(tab, 'size-guide'));
      },
      /** All products when categoryId is missing. */
      listing(categoryId?: string) {
        router.push(
          categoryId
            ? inTab('home', 'listing/[categoryId]', { categoryId })
            : inTab('home', 'listing'),
        );
      },
      photoSearch() {
        router.push(inTab('search', 'photo-search'));
      },
      checkout() {
        router.push(inTab('bag', 'checkout'));
      },
      /** `choosing` is true when the checkout asks for a pick-up store. */
      stores(choosing: boolean) {
        router.push(
          inTab(tab === 'bag' ? 'bag' : 'profile', 'stores', {
            choosing: String(choosing),
          }),
        );
      },
      signUp() {
        router.push('/shop/sign-up');
      },
      forgotPassword() {
        router.push('/shop/forgot-password');
      },
      /** iOS only: the date of birth on a calendar, in a native form sheet. */
      birthDate(current?: string) {
        router.push({
          pathname: '/shop/birth-date',
          params: current ? { current } : {},
        });
      },
    }),
    [tab],
  );
}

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
        router.replace('/shop/home');
      },
      /** Back to the login screens, with every tab as it was at the start. */
      leave() {
        router.replace('/shop/login');
      },
      /** Shows a tab; with `reset`, at its first screen. */
      showTab(tab: ShopTab, reset = false) {
        const group = `(${tab})`;
        navigatorWith(navigation, group)?.navigate(
          group,
          reset ? { screen: tabRoot(tab), pop: true } : undefined,
        );
      },
      /** Leaves the shop for the app's home screen. */
      leaveShop() {
        router.dismissTo('/');
      },
      openSettings() {
        router.push('/settings');
      },
    }),
    [navigation, store],
  );
}

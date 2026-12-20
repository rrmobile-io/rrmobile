import type { NavigationState, PartialState } from '@react-navigation/native';

// The names of the shop's screens, the same as the iOS app's, so a recording of either app
// names the same screens. A navigator that has not shown a screen yet is named by its first
// screen, and a sheet by the screen it opens over.
const names: Record<string, string> = {
  Auth: 'login',
  Login: 'login',
  SignUp: 'sign-up',
  BirthDate: 'sign-up',
  ForgotPassword: 'forgot-password',
  Tabs: 'home',
  HomeTab: 'home',
  Home: 'home',
  Listing: 'listing',
  SearchTab: 'search',
  Search: 'search',
  PhotoSearch: 'photo-search',
  Details: 'details',
  SizeGuide: 'details',
  BagTab: 'bag',
  Bag: 'bag',
  Checkout: 'checkout',
  ProfileTab: 'profile',
  Profile: 'profile',
  StoreLocator: 'store-locator',
};

/**
 * The screen name of the shop's current screen, without the "shop/" in front, such as "login"
 * or "details". The root navigator puts "shop/" before it. The shop's navigators decide the
 * names, so this file belongs to the shop: it follows the deepest route the shop shows.
 */
export function shopScreenName(
  state: NavigationState | PartialState<NavigationState> | undefined,
): string {
  if (!state || state.routes.length === 0) {
    return 'login';
  }
  const route = state.routes[state.index ?? state.routes.length - 1];
  if (route.state) {
    return shopScreenName(route.state);
  }
  return names[route.name] ?? route.name.toLowerCase();
}

import type { PathConfig } from '@react-navigation/native';
import type { ShopRootParamList } from './navigation';

// Links that open a shop screen directly, so a check does not have to tap its way there.
// The same screens the iOS app's "-startRoute shop/…" argument opens:
//   rrmobiledemo://shop/login, shop/sign-up, shop/forgot-password
//   rrmobiledemo://shop/home, shop/listing, shop/listing/dresses, shop/details/7
//   rrmobiledemo://shop/search, shop/photo-search, shop/bag, shop/checkout
//   rrmobiledemo://shop/profile, shop/stores
// A link past the login opens the shop as a guest. Each tab's first screen is put under the
// screen a link opens, so Back works as it does after tapping there.
export const shopLinking: PathConfig<ShopRootParamList> = {
  path: 'shop',
  screens: {
    Auth: {
      initialRouteName: 'Login',
      screens: {
        Login: 'login',
        SignUp: 'sign-up',
        ForgotPassword: 'forgot-password',
      },
    },
    Tabs: {
      screens: {
        HomeTab: {
          initialRouteName: 'Home',
          screens: {
            Home: 'home',
            Listing: 'listing/:categoryId?',
            Details: {
              path: 'details/:number',
              parse: { number: Number },
            },
          },
        },
        SearchTab: {
          initialRouteName: 'Search',
          screens: { Search: 'search', PhotoSearch: 'photo-search' },
        },
        BagTab: {
          initialRouteName: 'Bag',
          screens: { Bag: 'bag', Checkout: 'checkout' },
        },
        ProfileTab: {
          initialRouteName: 'Profile',
          screens: { Profile: 'profile', StoreLocator: 'stores' },
        },
      },
    },
  },
};

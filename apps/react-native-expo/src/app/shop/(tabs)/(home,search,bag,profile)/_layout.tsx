import { TabStackLayout } from '../../../../shop/layouts';

// The stack of each of the four tabs. Each starts at its own first screen, which a link to a
// screen deeper in the tab puts under it.
export const unstable_settings = {
  home: { anchor: 'home' },
  search: { anchor: 'search' },
  bag: { anchor: 'bag' },
  profile: { anchor: 'profile' },
};

export default TabStackLayout;

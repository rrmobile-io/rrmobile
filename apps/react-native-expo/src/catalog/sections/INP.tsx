import React, { useState } from 'react';
import { StyleSheet, View } from 'react-native';
import type { BuiltSection } from '../sections';
import { SectionPage } from '../components/Element';
import {
  ContentTypes,
  CursorAndSelection,
  DecoratedFields,
  FormattedFields,
  KeyboardsAndReturnKeys,
  KeywordCases,
  MultiLineInput,
  PlainFields,
  SecureFields,
  ShownAndHiddenPassword,
} from './inp/fields';
import {
  InputsInRecycledCells,
  KeyboardToolbarRow,
  SystemTextServices,
  TextEditors,
  ValuesSetByTheApp,
} from './inp/moreInputs';
import {
  SearchAlwaysShownDemo,
  SearchFields,
  SearchHiddenWhileScrollingDemo,
  SearchSuggestionsDemo,
  SearchWithSuggestions,
} from './inp/search';
import { SectionKeyboardToolbar, ToolbarSwitch } from './inp/toolbar';

// Catalog section INP: every way React Native takes typed text. Rows INP-01 to INP-13 mirror
// apps/android and apps/ios; INP-51 to INP-53 mirror the SwiftUI rows; INP-R01 and INP-R02
// exist in React Native only. Every value in a field is made up.

function TextInputSection() {
  // INP-52's toolbar is drawn here, over the page, while one of that row's fields has the focus.
  const [toolbarShown, setToolbarShown] = useState(false);
  return (
    <View style={styles.screen}>
      <ToolbarSwitch.Provider value={setToolbarShown}>
        <SectionPage testID="INP">
          <PlainFields />
          <FormattedFields />
          <SecureFields />
          <DecoratedFields />
          <KeyboardsAndReturnKeys />
          <MultiLineInput />
          <ShownAndHiddenPassword />
          <ContentTypes />
          <KeywordCases />
          <CursorAndSelection />
          <SearchFields />
          <SearchWithSuggestions />
          <TextEditors />
          <KeyboardToolbarRow />
          <SystemTextServices />
          <ValuesSetByTheApp />
          <InputsInRecycledCells />
        </SectionPage>
      </ToolbarSwitch.Provider>
      {toolbarShown ? <SectionKeyboardToolbar /> : null}
    </View>
  );
}

const styles = StyleSheet.create({
  screen: {
    flex: 1,
  },
});

export const section: BuiltSection = {
  screen: TextInputSection,
  rows: 17,
  demos: {
    'INP-12-always': {
      title: 'Always shown',
      screen: SearchAlwaysShownDemo,
    },
    'INP-12-scroll': {
      title: 'Hidden while scrolling',
      screen: SearchHiddenWhileScrollingDemo,
    },
    'INP-13-suggestions': {
      title: 'Suggestions',
      screen: SearchSuggestionsDemo,
    },
  },
};

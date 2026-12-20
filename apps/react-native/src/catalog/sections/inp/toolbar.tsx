import React, { createContext, useContext } from 'react';
import { StyleSheet, Text } from 'react-native';
import { KeyboardToolbar } from 'react-native-keyboard-controller';
import { useColors } from '../../../settings/Settings';
import { dark, light, Palette } from '../../../theme/colors';
import { type } from '../../../theme/type';

// The keyboard toolbar of row INP-52. The toolbar sits at the bottom of the screen and rides on
// the keyboard, so it is drawn by the section's screen, outside the page that scrolls, and only
// while one of the row's own fields has the focus: the rest of the page keeps a bare keyboard.

/** Tells the section's screen to show the toolbar, or to take it away. */
export const ToolbarSwitch = createContext<(shown: boolean) => void>(() => {});

export function useToolbarSwitch() {
  return useContext(ToolbarSwitch);
}

function toolbarTheme(palette: Palette) {
  return {
    primary: palette.primary,
    disabled: palette.outline,
    background: palette.surfaceContainerHigh,
    ripple: palette.outlineVariant,
  };
}

const theme = { light: toolbarTheme(light), dark: toolbarTheme(dark) };

export function SectionKeyboardToolbar() {
  const colors = useColors();
  return (
    <KeyboardToolbar theme={theme}>
      <KeyboardToolbar.Prev
        testID="INP-52-previous"
        accessibilityLabel="Previous"
      />
      <KeyboardToolbar.Next testID="INP-52-next" accessibilityLabel="Next" />
      <KeyboardToolbar.Content>
        <Text
          style={[
            type.labelMedium,
            styles.title,
            { color: colors.onSurfaceVariant },
          ]}
        >
          Delivery details
        </Text>
      </KeyboardToolbar.Content>
      <KeyboardToolbar.Done testID="INP-52-done" text="Done" />
    </KeyboardToolbar>
  );
}

const styles = StyleSheet.create({
  title: {
    textAlign: 'center',
  },
});

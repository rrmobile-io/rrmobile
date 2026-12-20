import React, { useState } from 'react';
import { ScrollView, StyleSheet, Text, View } from 'react-native';
import DateTimePicker from '@react-native-community/datetimepicker';
import { useColors, useSettings } from '../../settings/Settings';
import { type } from '../../theme/type';
import { TextButton } from '../components/ShopComponents';
import { AuthScreenProps } from '../navigation';
import { birthDateRange, dateFromKey, dateKey } from './birthDate';

/**
 * The date of birth, chosen on a calendar in a native form sheet (catalog rows OVL-08 and
 * OVL-06). iOS only: Android opens its own date dialog from the sign-up screen. The sheet draws
 * its own bar, with Cancel and OK, and hands the date back to the sign-up screen.
 */
export function BirthDateSheet({
  navigation,
  route,
}: AuthScreenProps<'BirthDate'>) {
  const colors = useColors();
  const { isDark } = useSettings();
  const current = route.params?.current;
  const [draft, setDraft] = useState(
    current ? dateFromKey(current) : birthDateRange.start,
  );

  return (
    <View
      testID="SHP-02-date-sheet"
      style={[styles.page, { backgroundColor: colors.background }]}
    >
      <View style={styles.bar}>
        <TextButton title="Cancel" onPress={() => navigation.goBack()} />
        <Text
          accessibilityRole="header"
          style={[type.titleMedium, { color: colors.onSurface }]}
        >
          Date of birth
        </Text>
        <TextButton
          testID="SHP-02-date-picker-ok"
          title="OK"
          onPress={() =>
            navigation.popTo(
              'SignUp',
              { birthDate: dateKey(draft) },
              { merge: true },
            )
          }
        />
      </View>
      <ScrollView contentContainerStyle={styles.content}>
        <DateTimePicker
          testID="SHP-02-date-picker"
          value={draft}
          mode="date"
          display="inline"
          minimumDate={birthDateRange.min}
          maximumDate={birthDateRange.max}
          themeVariant={isDark ? 'dark' : 'light'}
          accentColor={colors.accent}
          onChange={(_event, date) => {
            if (date) {
              setDraft(date);
            }
          }}
        />
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  page: {
    flex: 1,
  },
  bar: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: 12,
    paddingTop: 12,
  },
  content: {
    paddingHorizontal: 16,
    paddingBottom: 24,
  },
});

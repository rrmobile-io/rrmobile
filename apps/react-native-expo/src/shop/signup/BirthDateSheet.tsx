import React, { useState } from 'react';
import { ScrollView, StyleSheet, Text, View } from 'react-native';
import DateTimePicker from '@react-native-community/datetimepicker';
import { useColors, useSettings } from '../../settings/Settings';
import { type } from '../../theme/type';
import { TextButton } from '../components/ShopComponents';
import type { ParamListBase } from 'expo-router/react-navigation';
import type { NativeStackNavigationProp } from 'expo-router';
import { useLocalSearchParams, useNavigation } from 'expo-router';
import { birthDateRange, dateFromKey, dateKey } from './birthDate';

/**
 * The date of birth, chosen on a calendar in a native form sheet (catalog rows OVL-08 and
 * OVL-06). iOS only: Android opens its own date dialog from the sign-up screen. The sheet draws
 * its own bar, with Cancel and OK, and hands the date back to the sign-up screen.
 */
export function BirthDateSheet() {
  const navigation = useNavigation<NativeStackNavigationProp<ParamListBase>>();
  const colors = useColors();
  const { isDark } = useSettings();
  const { current } = useLocalSearchParams<{ current?: string }>();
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
              'sign-up',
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

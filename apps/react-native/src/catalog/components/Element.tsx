import React from 'react';
import { ScrollView, StyleSheet, Text, View, ViewStyle } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useColors } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { monospace, type } from '../../theme/type';

/**
 * One catalog element: its ID, a title, and the element itself. The ID, such as TXT-01, is the
 * row's testID, so it is the row's identifier on both platforms. The row keeps its own native
 * view (collapsable false), so the ID is never flattened away with it.
 */
export function Element({
  id,
  title,
  note,
  children,
}: {
  id: string;
  title: string;
  note?: string;
  children?: React.ReactNode;
}) {
  const colors = useColors();
  return (
    <View
      testID={id}
      collapsable={false}
      style={[styles.row, { borderBottomColor: colors.outlineVariant }]}
    >
      <View style={styles.header}>
        <CodeChip code={id} />
        <Text
          style={[type.titleMedium, styles.title, { color: colors.onSurface }]}
        >
          {title}
        </Text>
      </View>
      {note ? (
        <Text
          style={[
            type.bodySmall,
            styles.note,
            { color: colors.onSurfaceVariant },
          ]}
        >
          {note}
        </Text>
      ) : null}
      <View style={styles.content}>{children}</View>
    </View>
  );
}

/** The small label that shows a section code or an element ID. */
export function CodeChip({ code }: { code: string }) {
  const colors = useColors();
  return (
    <View style={[styles.chip, { backgroundColor: colors.primary }]}>
      <Text style={[monospace, styles.chipText, { color: colors.onPrimary }]}>
        {code}
      </Text>
    </View>
  );
}

/** A quiet caption above a sample, saying which variant it shows. */
export function Caption({ children }: { children: React.ReactNode }) {
  const colors = useColors();
  return (
    <Text
      style={[
        type.labelSmall,
        styles.caption,
        { color: colors.onSurfaceVariant },
      ]}
    >
      {children}
    </Text>
  );
}

/** A line under a sample that reports what the sample did: a value, a count, the last action. */
export function Readout({
  children,
  testID,
}: {
  children: React.ReactNode;
  testID?: string;
}) {
  const colors = useColors();
  return (
    <Text
      testID={testID}
      style={[monospace, styles.readout, { color: colors.onSurfaceVariant }]}
    >
      {children}
    </Text>
  );
}

/** Stands in for a row that runs on the other platform only. */
export function OtherPlatformOnly({
  platform,
}: {
  platform: 'Android' | 'iOS';
}) {
  const colors = useColors();
  return (
    <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
      {`Only on ${platform}. This phone shows nothing here.`}
    </Text>
  );
}

/** A row of samples side by side, wrapping onto more lines when they do not fit. */
export function SampleRow({
  children,
  style,
}: {
  children: React.ReactNode;
  style?: ViewStyle;
}) {
  return <View style={[styles.sampleRow, style]}>{children}</View>;
}

/** The page of one section: its rows, one under another, in a scroll view. */
export function SectionPage({
  testID,
  children,
}: {
  testID: string;
  children: React.ReactNode;
}) {
  const colors = useColors();
  const insets = useSafeAreaInsets();
  return (
    <ScrollView
      testID={testID}
      style={{ backgroundColor: colors.background }}
      contentContainerStyle={[
        styles.page,
        { paddingBottom: 48 + insets.bottom },
      ]}
      contentInsetAdjustmentBehavior="automatic"
    >
      {children}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  row: {
    paddingVertical: 16,
    borderBottomWidth: StyleSheet.hairlineWidth,
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  title: {
    flexShrink: 1,
  },
  note: {
    marginTop: 4,
  },
  content: {
    marginTop: 12,
    gap: 4,
    alignItems: 'flex-start',
  },
  chip: {
    paddingHorizontal: 8,
    paddingVertical: 3,
    borderRadius: radius.extraSmall,
  },
  chipText: {
    fontSize: 11,
    fontWeight: '500',
  },
  caption: {
    marginTop: 8,
    marginBottom: 2,
  },
  readout: {
    fontSize: 13,
    marginTop: 2,
  },
  sampleRow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    alignItems: 'center',
    gap: 12,
  },
  page: {
    paddingHorizontal: 20,
  },
});

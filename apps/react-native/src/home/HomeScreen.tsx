import React from 'react';
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { builtSections } from '../catalog/sections/index';
import { catalogSections } from '../catalog/sections';
import type { RootScreenProps } from '../navigation/types';
import { useColors } from '../settings/Settings';
import { radius } from '../theme/colors';
import { type } from '../theme/type';

/** The first screen: the way into the shop and into the catalog. */
export function HomeScreen({ navigation }: RootScreenProps<'Home'>) {
  const colors = useColors();
  const insets = useSafeAreaInsets();
  const built = Object.values(builtSections);
  const rows = built.reduce((sum, section) => sum + (section?.rows ?? 0), 0);

  return (
    <ScrollView
      testID="HOME"
      style={{ backgroundColor: colors.background }}
      contentContainerStyle={[
        styles.page,
        { paddingBottom: 32 + insets.bottom },
      ]}
      contentInsetAdjustmentBehavior="automatic"
    >
      <Text style={[type.labelLarge, styles.kicker, { color: colors.accent }]}>
        EXAMPLE APP
      </Text>
      <Text
        style={[
          type.displaySmall,
          styles.headline,
          { color: colors.onSurface },
        ]}
      >
        {'React Native,\nbare.'}
      </Text>
      <Text
        style={[
          type.bodyLarge,
          styles.lead,
          { color: colors.onSurfaceVariant },
        ]}
      >
        Two ways to exercise the recorder: a realistic shop, and a catalog of
        every React Native element.
      </Text>

      <HomeCard
        testID="HOME-shop"
        kicker="REALISTIC FLOW"
        title="Shop"
        caption="Clothes, shoes and accessories. Starts at login."
        container={colors.primary}
        content={colors.onPrimary}
        onPress={() => navigation.navigate('Shop')}
      />
      <HomeCard
        testID="HOME-catalog"
        kicker={`${catalogSections.length} SECTIONS, ${rows} ELEMENTS`}
        title="Catalog"
        caption="Every React Native element, one section at a time."
        container={colors.surfaceContainerHigh}
        content={colors.onSurface}
        onPress={() => navigation.navigate('Catalog')}
      />

      <Text
        style={[
          type.bodySmall,
          styles.footnote,
          { color: colors.onSurfaceVariant },
        ]}
      >
        {`${built.length} of ${catalogSections.length} catalog sections are built. The app does not record yet: the React Native SDK is not built.`}
      </Text>
    </ScrollView>
  );
}

function HomeCard(props: {
  testID: string;
  kicker: string;
  title: string;
  caption: string;
  container: string;
  content: string;
  onPress: () => void;
}) {
  return (
    <Pressable
      testID={props.testID}
      accessibilityRole="button"
      onPress={props.onPress}
      style={({ pressed }) => [
        styles.card,
        { backgroundColor: props.container },
        pressed && styles.pressed,
      ]}
    >
      <Text
        style={[type.labelMedium, styles.cardKicker, { color: props.content }]}
      >
        {props.kicker}
      </Text>
      <Text
        style={[type.displaySmall, styles.cardTitle, { color: props.content }]}
      >
        {props.title}
      </Text>
      <Text
        style={[type.bodyMedium, styles.cardCaption, { color: props.content }]}
      >
        {props.caption}
      </Text>
      <View style={styles.spacer} />
      <Text style={[type.labelLarge, { color: props.content }]}>Open ›</Text>
    </Pressable>
  );
}

const styles = StyleSheet.create({
  page: {
    paddingHorizontal: 24,
  },
  kicker: {
    letterSpacing: 3,
    marginTop: 8,
  },
  headline: {
    marginTop: 8,
  },
  lead: {
    marginTop: 12,
  },
  card: {
    marginTop: 16,
    padding: 24,
    minHeight: 184,
    borderRadius: radius.large,
    borderCurve: 'continuous',
  },
  pressed: {
    opacity: 0.92,
    transform: [{ scale: 0.98 }],
  },
  cardKicker: {
    letterSpacing: 2,
  },
  cardTitle: {
    marginTop: 8,
  },
  cardCaption: {
    marginTop: 4,
  },
  spacer: {
    flexGrow: 1,
    minHeight: 24,
  },
  footnote: {
    marginTop: 24,
  },
});

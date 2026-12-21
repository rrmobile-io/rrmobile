import React from 'react';
import { FlatList, Pressable, StyleSheet, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import type { RootScreenProps } from '../navigation/types';
import { useColors } from '../settings/Settings';
import { type } from '../theme/type';
import { CodeChip } from './components/Element';
import { catalogSections, sectionTitle } from './sections';
import { builtSections, catalogDemos } from './sections/index';

/** The list of the catalog's sections. */
export function CatalogScreen({ navigation }: RootScreenProps<'Catalog'>) {
  const colors = useColors();
  const insets = useSafeAreaInsets();
  return (
    <FlatList
      testID="CATALOG"
      style={{ backgroundColor: colors.background }}
      contentInsetAdjustmentBehavior="automatic"
      contentContainerStyle={{ paddingBottom: insets.bottom }}
      data={catalogSections}
      keyExtractor={section => section.code}
      renderItem={({ item }) => {
        const built = builtSections[item.code];
        return (
          <Pressable
            testID={`CATALOG-${item.code}`}
            accessibilityRole="button"
            onPress={() =>
              navigation.navigate('CatalogSection', { code: item.code })
            }
            style={({ pressed }) => [
              styles.row,
              { borderBottomColor: colors.outlineVariant },
              pressed && { backgroundColor: colors.surfaceContainer },
            ]}
          >
            <CodeChip code={item.code} />
            <View style={styles.text}>
              <Text style={[type.titleMedium, { color: colors.onSurface }]}>
                {item.title}
              </Text>
              <Text
                style={[type.bodySmall, { color: colors.onSurfaceVariant }]}
              >
                {built ? `${built.rows} elements` : 'Not built yet'}
              </Text>
            </View>
            <Text
              style={[type.titleMedium, { color: colors.onSurfaceVariant }]}
            >
              ›
            </Text>
          </Pressable>
        );
      }}
    />
  );
}

/** One section's screen, or a notice while it is not built. */
export function CatalogSectionScreen({
  route,
}: RootScreenProps<'CatalogSection'>) {
  const Screen =
    builtSections[route.params.code as keyof typeof builtSections]?.screen;
  return Screen ? (
    <Screen />
  ) : (
    <NotBuilt what={`The ${sectionTitle(route.params.code)} section`} />
  );
}

/** A screen that one catalog row opens. */
export function CatalogDemoScreen({ route }: RootScreenProps<'CatalogDemo'>) {
  const Screen = catalogDemos[route.params.id]?.screen;
  return Screen ? <Screen /> : <NotBuilt what={route.params.id} />;
}

function NotBuilt({ what }: { what: string }) {
  const colors = useColors();
  return (
    <View
      testID="NOT-BUILT"
      style={[styles.notBuilt, { backgroundColor: colors.background }]}
    >
      <Text style={[type.titleLarge, { color: colors.onSurface }]}>
        Not built yet
      </Text>
      <Text
        style={[
          type.bodyMedium,
          styles.notBuiltText,
          { color: colors.onSurfaceVariant },
        ]}
      >
        {`${what} comes in a later batch.`}
      </Text>
    </View>
  );
}

const styles = StyleSheet.create({
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 16,
    paddingHorizontal: 20,
    paddingVertical: 14,
    borderBottomWidth: StyleSheet.hairlineWidth,
  },
  text: {
    flex: 1,
    gap: 2,
  },
  notBuilt: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    padding: 32,
  },
  notBuiltText: {
    marginTop: 8,
    textAlign: 'center',
  },
});

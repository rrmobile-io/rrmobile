import React, { useState } from 'react';
import { Pressable, StyleSheet, Switch, Text, View } from 'react-native';
import {
  BottomSheetBackdrop,
  BottomSheetBackdropProps,
  BottomSheetModal,
  BottomSheetScrollView,
} from '@gorhom/bottom-sheet';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useColors } from '../../settings/Settings';
import { type } from '../../theme/type';
import { products } from '../data/shopData';
import {
  allSizes,
  colorGroups,
  matchesFilters,
  matchesQuery,
  noFilters,
  priceCeiling,
  priceFloor,
  priceLabel,
  SearchFilters,
} from '../data/searchFilters';
import { ShopChip } from '../components/ProductViews';
import { RangeSlider } from '../components/RangeSlider';
import { Divider, TextButton } from '../components/ShopComponents';

function renderBackdrop(props: BottomSheetBackdropProps) {
  return (
    <BottomSheetBackdrop {...props} appearsOnIndex={0} disappearsOnIndex={-1} />
  );
}

/**
 * The filters, in a sheet that opens at half height and can be pulled to almost full height
 * (catalog row OVL-06). It works on a copy: nothing changes until Show is tapped. The sheet
 * is drawn in React Native views by @gorhom/bottom-sheet, over a backdrop.
 */
export function FilterSheet({
  ref,
  filters,
  query,
  onApply,
}: {
  ref: React.RefObject<BottomSheetModal | null>;
  filters: SearchFilters;
  query: string;
  onApply: (filters: SearchFilters) => void;
}) {
  const colors = useColors();
  const insets = useSafeAreaInsets();
  const [draft, setDraft] = useState(filters);

  const matchCount = products.filter(
    item => matchesQuery(item, query) && matchesFilters(draft, item),
  ).length;

  const toggleIn = <T,>(list: T[], value: T) =>
    list.includes(value)
      ? list.filter(item => item !== value)
      : [...list, value];

  return (
    <BottomSheetModal
      ref={ref}
      snapPoints={['50%', '90%']}
      enableDynamicSizing={false}
      backdropComponent={renderBackdrop}
      // Every opening starts from the filters in use.
      onChange={index => {
        if (index === 0) {
          setDraft(filters);
        }
      }}
      backgroundStyle={{ backgroundColor: colors.background }}
      handleIndicatorStyle={{ backgroundColor: colors.outline }}
    >
      <View testID="SHP-06-filter-sheet" style={styles.header}>
        <TextButton
          testID="SHP-06-filter-reset"
          title="Reset"
          onPress={() => setDraft(noFilters)}
        />
        <Text
          accessibilityRole="header"
          style={[type.titleMedium, { color: colors.onSurface }]}
        >
          Filters
        </Text>
        <TextButton
          testID="SHP-06-filter-apply"
          title={`Show ${matchCount}`}
          onPress={() => {
            onApply(draft);
            ref.current?.dismiss();
          }}
        />
      </View>
      <BottomSheetScrollView
        contentContainerStyle={[
          styles.content,
          { paddingBottom: 32 + insets.bottom },
        ]}
      >
        <View style={styles.section}>
          <View style={styles.priceRow}>
            <Text style={[type.titleMedium, { color: colors.onSurface }]}>
              Price
            </Text>
            <Text
              testID="SHP-06-price-label"
              style={[
                type.bodyMedium,
                styles.tabular,
                { color: colors.onSurfaceVariant },
              ]}
            >
              {priceLabel(draft)}
            </Text>
          </View>
          <RangeSlider
            testID="SHP-06-price"
            low={draft.minPrice}
            high={draft.maxPrice}
            min={priceFloor}
            max={priceCeiling}
            step={5}
            valueLabel={value => `$${value}`}
            onChange={(minPrice, maxPrice) =>
              setDraft(current => ({ ...current, minPrice, maxPrice }))
            }
          />
        </View>

        <View style={styles.section}>
          <Text style={[type.titleMedium, { color: colors.onSurface }]}>
            Size
          </Text>
          <View style={styles.flow}>
            {allSizes.map(size => (
              <ShopChip
                key={size}
                testID={`SHP-06-size-${size}`}
                title={size}
                showsCheck
                selected={draft.sizes.includes(size)}
                onPress={() =>
                  setDraft(current => ({
                    ...current,
                    sizes: toggleIn(current.sizes, size),
                  }))
                }
              />
            ))}
          </View>
        </View>

        <View style={styles.section}>
          <Text style={[type.titleMedium, { color: colors.onSurface }]}>
            Colour
          </Text>
          <View style={styles.swatches}>
            {colorGroups.map(group => {
              const selected = draft.colors.includes(group.id);
              return (
                <Pressable
                  key={group.id}
                  testID={`SHP-06-color-${group.id}`}
                  accessibilityRole="button"
                  accessibilityLabel={group.label}
                  accessibilityState={{ selected }}
                  onPress={() =>
                    setDraft(current => ({
                      ...current,
                      colors: toggleIn(current.colors, group.id),
                    }))
                  }
                  style={styles.swatchButton}
                >
                  <View
                    style={[
                      styles.swatchRing,
                      {
                        borderColor: selected
                          ? colors.primary
                          : colors.outlineVariant,
                      },
                      selected ? styles.thick : styles.thin,
                    ]}
                  >
                    <View
                      style={[styles.swatch, { backgroundColor: group.hex }]}
                    >
                      {selected ? (
                        <Ionicons
                          name="checkmark"
                          size={16}
                          color={group.needsDarkCheck ? '#1B1B1B' : '#FFFFFF'}
                        />
                      ) : null}
                    </View>
                  </View>
                  <Text style={[type.labelSmall, { color: colors.onSurface }]}>
                    {group.label}
                  </Text>
                </Pressable>
              );
            })}
          </View>
        </View>

        <View>
          <SwitchRow
            testID="SHP-06-sale"
            title="On sale only"
            value={draft.onSaleOnly}
            onChange={onSaleOnly =>
              setDraft(current => ({ ...current, onSaleOnly }))
            }
          />
          <Divider />
          <SwitchRow
            testID="SHP-06-new"
            title="New in only"
            value={draft.newOnly}
            onChange={newOnly => setDraft(current => ({ ...current, newOnly }))}
          />
          <Divider />
          <SwitchRow
            testID="SHP-06-nearby"
            title="In stock near me"
            detail="Not available yet"
            value={false}
            disabled
            onChange={() => {}}
          />
        </View>
      </BottomSheetScrollView>
    </BottomSheetModal>
  );
}

function SwitchRow({
  testID,
  title,
  detail,
  value,
  disabled = false,
  onChange,
}: {
  testID: string;
  title: string;
  detail?: string;
  value: boolean;
  disabled?: boolean;
  onChange: (value: boolean) => void;
}) {
  const colors = useColors();
  return (
    <View style={styles.switchRow}>
      <View style={styles.switchText}>
        <Text
          style={[
            type.bodyLarge,
            { color: disabled ? colors.onSurfaceVariant : colors.onSurface },
          ]}
        >
          {title}
        </Text>
        {detail ? (
          <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
            {detail}
          </Text>
        ) : null}
      </View>
      <Switch
        testID={testID}
        accessibilityLabel={title}
        value={value}
        disabled={disabled}
        onValueChange={onChange}
        trackColor={{ true: colors.accent, false: colors.surfaceVariant }}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: 16,
  },
  content: {
    paddingHorizontal: 24,
    paddingTop: 8,
    gap: 20,
  },
  section: {
    gap: 8,
  },
  priceRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'baseline',
  },
  tabular: {
    fontVariant: ['tabular-nums'],
  },
  flow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 8,
  },
  swatches: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 12,
  },
  swatchButton: {
    alignItems: 'center',
    gap: 4,
  },
  swatchRing: {
    width: 44,
    height: 44,
    borderRadius: 22,
    padding: 4,
  },
  swatch: {
    flex: 1,
    borderRadius: 18,
    alignItems: 'center',
    justifyContent: 'center',
  },
  switchRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    paddingVertical: 10,
  },
  switchText: {
    flex: 1,
  },
  thick: {
    borderWidth: 2,
  },
  thin: {
    borderWidth: 1,
  },
});

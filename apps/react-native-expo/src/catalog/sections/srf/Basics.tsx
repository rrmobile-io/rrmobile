import React, { useState } from 'react';
import {
  I18nManager,
  Platform,
  Pressable,
  SectionList,
  StyleSheet,
  Switch,
  Text,
  View,
} from 'react-native';
import { Image } from 'expo-image';
import { Ionicons } from '@expo/vector-icons';
import { demoImage, productImage } from '../../../data/demoImages';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { Caption, Element, Readout } from '../../components/Element';
import { DemoButton } from './parts';

// Rows SRF-01 to SRF-05: backgrounds, cards, list rows, grouped rows and dividers.

// MARK: SRF-01

export function ShapedBackgrounds() {
  const colors = useColors();
  return (
    <Element
      id="SRF-01"
      title="A background in a shape"
      note="elevation draws on Android only, the shadow props on iOS only, and boxShadow on both. borderCurve is iOS only."
    >
      <Caption>backgroundColor and borderRadius</Caption>
      <ShapeCard
        testID="SRF-01-filled"
        title="Filled"
        style={{ backgroundColor: colors.surfaceContainerHigh }}
      />
      <Caption>borderRadius 24, borderCurve continuous, and circular</Caption>
      <View style={styles.sampleLine}>
        <View
          testID="SRF-01-continuous"
          style={[
            styles.square,
            styles.curveContinuous,
            { backgroundColor: colors.accent },
          ]}
        />
        <View
          testID="SRF-01-circular"
          style={[
            styles.square,
            styles.curveCircular,
            { backgroundColor: colors.primary },
          ]}
        />
        <View
          testID="SRF-01-circle"
          style={[styles.circle, { backgroundColor: colors.primary }]}
        >
          <Text style={[type.labelLarge, { color: colors.onPrimary }]}>42</Text>
        </View>
      </View>
      <Caption>A border</Caption>
      <ShapeCard
        testID="SRF-01-outlined"
        title="Outlined"
        style={[styles.border, { borderColor: colors.outline }]}
      />
      <Caption>Shadow with elevation: 0, 4 and 12</Caption>
      <View style={styles.sampleLine}>
        {[0, 4, 12].map(elevation => (
          <View
            key={elevation}
            testID={`SRF-01-elevation-${elevation}`}
            style={[
              styles.shadowBox,
              { backgroundColor: colors.surfaceContainerLowest, elevation },
            ]}
          >
            <Text style={[type.labelMedium, { color: colors.onSurface }]}>
              {elevation}
            </Text>
          </View>
        ))}
      </View>
      <Caption>
        Shadow with shadowColor, shadowOffset, shadowOpacity, shadowRadius
      </Caption>
      <View style={styles.sampleLine}>
        <View
          testID="SRF-01-shadow-props"
          style={[
            styles.shadowBox,
            styles.shadowProps,
            { backgroundColor: colors.surfaceContainerLowest },
          ]}
        >
          <Text style={[type.labelMedium, { color: colors.onSurface }]}>
            shadow*
          </Text>
        </View>
      </View>
      <Caption>Shadow with boxShadow: outset, spread and inset</Caption>
      <View style={styles.sampleLine}>
        <View
          testID="SRF-01-box-shadow"
          style={[
            styles.shadowBox,
            styles.boxShadowOutset,
            { backgroundColor: colors.surfaceContainerLowest },
          ]}
        >
          <Text style={[type.labelMedium, { color: colors.onSurface }]}>
            outset
          </Text>
        </View>
        <View
          testID="SRF-01-box-shadow-spread"
          style={[
            styles.shadowBox,
            styles.boxShadowSpread,
            { backgroundColor: colors.surfaceContainerLowest },
          ]}
        >
          <Text style={[type.labelMedium, { color: colors.onSurface }]}>
            spread
          </Text>
        </View>
        <View
          testID="SRF-01-box-shadow-inset"
          style={[
            styles.shadowBox,
            styles.boxShadowInset,
            { backgroundColor: colors.surfaceContainerLowest },
          ]}
        >
          <Text style={[type.labelMedium, { color: colors.onSurface }]}>
            inset
          </Text>
        </View>
      </View>
      <Readout>{`Platform: ${Platform.OS}`}</Readout>
    </Element>
  );
}

function ShapeCard({
  testID,
  title,
  style,
}: {
  testID: string;
  title: string;
  style: React.ComponentProps<typeof View>['style'];
}) {
  const colors = useColors();
  return (
    <View testID={testID} style={[styles.shapeCard, style]}>
      <Text style={[type.titleMedium, { color: colors.onSurface }]}>
        {title}
      </Text>
      <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
        A title and a line of text on a background.
      </Text>
    </View>
  );
}

// MARK: SRF-02

type CardKind = 'card' | 'elevated' | 'outlined';

export function Cards() {
  const [taps, setTaps] = useState(0);
  const [adds, setAdds] = useState(0);
  const kinds: [CardKind, string][] = [
    ['card', 'Card'],
    ['elevated', 'ElevatedCard'],
    ['outlined', 'OutlinedCard'],
  ];
  return (
    <Element
      id="SRF-02"
      title="Card, ElevatedCard, OutlinedCard"
      note="Each card holds a photo, two texts and a button. The second card of each pair can be tapped."
    >
      {kinds.map(([kind, name], index) => (
        <React.Fragment key={kind}>
          <ProductCard
            kind={kind}
            testID={`SRF-02-${kind}-static`}
            title={name}
            body="Static: a View."
            product={index + 1}
            onAdd={() => setAdds(count => count + 1)}
          />
          <ProductCard
            kind={kind}
            testID={`SRF-02-${kind}`}
            title={`${name}, pressable`}
            body={`A Pressable. Taps on any card: ${taps}`}
            product={index + 4}
            onPress={() => setTaps(count => count + 1)}
            onAdd={() => setAdds(count => count + 1)}
          />
        </React.Fragment>
      ))}
      <Readout testID="SRF-02-result">{`taps: ${taps}, added: ${adds}`}</Readout>
    </Element>
  );
}

function ProductCard({
  kind,
  testID,
  title,
  body,
  product,
  onPress,
  onAdd,
}: {
  kind: CardKind;
  testID: string;
  title: string;
  body: string;
  product: number;
  onPress?: () => void;
  onAdd: () => void;
}) {
  const colors = useColors();
  const look = {
    card: { backgroundColor: colors.surfaceContainerHighest },
    elevated: [
      styles.elevated,
      { backgroundColor: colors.surfaceContainerLow },
    ],
    outlined: [
      styles.border,
      {
        backgroundColor: colors.background,
        borderColor: colors.outlineVariant,
      },
    ],
  }[kind];
  const content = (
    <>
      <Image
        source={{ uri: productImage(product) }}
        style={[styles.cardPhoto, { backgroundColor: colors.surfaceVariant }]}
        accessibilityIgnoresInvertColors
      />
      <View style={styles.cardText}>
        <Text style={[type.titleMedium, { color: colors.onSurface }]}>
          {title}
        </Text>
        <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
          {body}
        </Text>
        <DemoButton testID={`${testID}-button`} label="Add" onPress={onAdd} />
      </View>
    </>
  );
  if (!onPress) {
    return (
      <View testID={testID} style={[styles.card, look]}>
        {content}
      </View>
    );
  }
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      onPress={onPress}
      style={({ pressed }) => [styles.card, look, pressed && styles.pressed]}
    >
      {content}
    </Pressable>
  );
}

// MARK: SRF-03

export function ListRows() {
  const colors = useColors();
  const [last, setLast] = useState('none');
  const row = (
    testID: string,
    lines: { overline?: string; headline: string; supporting?: string },
    extras: { avatar?: string; value?: string } = {},
  ) => (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      onPress={() => setLast(lines.headline)}
      style={({ pressed }) => [
        styles.listRow,
        { borderBottomColor: colors.outlineVariant },
        pressed && { backgroundColor: colors.surfaceContainer },
      ]}
    >
      {extras.avatar ? (
        <Image
          testID={`${testID}-avatar`}
          source={{ uri: extras.avatar }}
          style={[styles.avatar, { backgroundColor: colors.surfaceVariant }]}
        />
      ) : null}
      <View style={styles.listText}>
        {lines.overline ? (
          <Text style={[type.labelSmall, { color: colors.onSurfaceVariant }]}>
            {lines.overline}
          </Text>
        ) : null}
        <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
          {lines.headline}
        </Text>
        {lines.supporting ? (
          <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
            {lines.supporting}
          </Text>
        ) : null}
      </View>
      {extras.value ? (
        <Text
          testID={`${testID}-value`}
          style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}
        >
          {extras.value}
        </Text>
      ) : null}
      <Ionicons
        name="chevron-forward"
        size={18}
        color={colors.onSurfaceVariant}
        style={styles.chevron}
      />
    </Pressable>
  );
  return (
    <Element id="SRF-03" title="A list row">
      <View style={[styles.listBox, { borderTopColor: colors.outlineVariant }]}>
        {row('SRF-03-one', { headline: 'One line' })}
        {row(
          'SRF-03-two',
          {
            headline: 'Two lines',
            supporting: 'The second line is smaller and quieter',
          },
          { value: '$129.00' },
        )}
        {row(
          'SRF-03-three',
          {
            overline: 'ORDER RR-10482',
            headline: 'Three lines',
            supporting: 'Delivered on 2 November',
          },
          { avatar: demoImage('review-01'), value: '2 items' },
        )}
        {row(
          'SRF-03-avatar',
          { headline: 'Amara Lind', supporting: 'Reviewed the Linen Midi' },
          { avatar: demoImage('review-02') },
        )}
      </View>
      <Readout testID="SRF-03-result">{`last tapped: ${last}`}</Readout>
    </Element>
  );
}

// MARK: SRF-04

type IoniconName = React.ComponentProps<typeof Ionicons>['name'];
type GroupedItem = {
  key: string;
  label: string;
  icon: IoniconName;
  value?: string;
};
type GroupedSection = { title: string; footer: string; data: GroupedItem[] };

const groupedSections: GroupedSection[] = [
  {
    title: 'Account',
    footer: 'Only you can see these.',
    data: [
      { key: 'details', label: 'Personal details', icon: 'person-outline' },
      { key: 'addresses', label: 'Addresses', icon: 'home-outline' },
      { key: 'payment', label: 'Payment', icon: 'card-outline' },
    ],
  },
  {
    title: 'Preferences',
    footer: 'A footer explains the rows above it.',
    data: [
      { key: 'updates', label: 'Order updates', icon: 'notifications-outline' },
      {
        key: 'language',
        label: 'Language',
        icon: 'language-outline',
        value: 'English',
      },
    ],
  },
];

export function GroupedRows() {
  const colors = useColors();
  const [updates, setUpdates] = useState(true);
  return (
    <Element
      id="SRF-04"
      title="Grouped rows"
      note="A SectionList drawn like an inset grouped list. The first and the last row of each group have round corners; the rows between them do not."
    >
      <SectionList
        testID="SRF-04-list"
        style={[
          styles.groupedList,
          { backgroundColor: colors.surfaceContainer },
        ]}
        scrollEnabled={false}
        sections={groupedSections}
        keyExtractor={item => item.key}
        stickySectionHeadersEnabled={false}
        renderSectionHeader={({ section }) => (
          <Text
            style={[
              type.labelMedium,
              styles.groupHeader,
              { color: colors.onSurfaceVariant },
            ]}
          >
            {section.title.toUpperCase()}
          </Text>
        )}
        renderSectionFooter={({ section }) => (
          <Text
            style={[
              type.bodySmall,
              styles.groupFooter,
              { color: colors.onSurfaceVariant },
            ]}
          >
            {section.footer}
          </Text>
        )}
        renderItem={({ item, index, section }) => {
          const first = index === 0;
          const last = index === section.data.length - 1;
          return (
            <View
              testID={`SRF-04-${item.key}`}
              style={[
                styles.groupRow,
                { backgroundColor: colors.surfaceContainerLowest },
                first && styles.groupFirst,
                last && styles.groupLast,
              ]}
            >
              <Ionicons name={item.icon} size={20} color={colors.onSurface} />
              <Text
                style={[
                  type.bodyLarge,
                  styles.listText,
                  { color: colors.onSurface },
                ]}
              >
                {item.label}
              </Text>
              {item.key === 'updates' ? (
                <Switch
                  testID="SRF-04-updates-switch"
                  value={updates}
                  onValueChange={setUpdates}
                />
              ) : item.value ? (
                <Text
                  style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}
                >
                  {item.value}
                </Text>
              ) : (
                <Ionicons
                  name="chevron-forward"
                  size={18}
                  color={colors.onSurfaceVariant}
                  style={styles.chevron}
                />
              )}
              {!last ? (
                <View
                  style={[
                    styles.groupSeparator,
                    { backgroundColor: colors.outlineVariant },
                  ]}
                />
              ) : null}
            </View>
          );
        }}
      />
    </Element>
  );
}

// MARK: SRF-05

export function Dividers() {
  const colors = useColors();
  return (
    <Element id="SRF-05" title="HorizontalDivider, VerticalDivider">
      <Caption>Horizontal: StyleSheet.hairlineWidth</Caption>
      <Text style={[type.bodyMedium, { color: colors.onSurface }]}>Above</Text>
      <View
        testID="SRF-05-horizontal"
        style={[styles.hairline, { backgroundColor: colors.outlineVariant }]}
      />
      <Text style={[type.bodyMedium, { color: colors.onSurface }]}>Below</Text>
      <Caption>Vertical, in a row</Caption>
      <View style={styles.dividerRow}>
        <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
          Size M
        </Text>
        <View
          testID="SRF-05-vertical"
          style={[styles.vertical, { backgroundColor: colors.outlineVariant }]}
        />
        <Text style={[type.bodyMedium, { color: colors.onSurface }]}>Oat</Text>
        <View
          style={[styles.vertical, { backgroundColor: colors.outlineVariant }]}
        />
        <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
          In stock
        </Text>
      </View>
      <Caption>Thicker, 4 points, in a color</Caption>
      <View
        testID="SRF-05-thick"
        style={[styles.thick, { backgroundColor: colors.accent }]}
      />
      <Caption>A divider drawn as a border on a view</Caption>
      <View
        testID="SRF-05-border"
        style={[styles.borderDivider, { borderBottomColor: colors.outline }]}
      >
        <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
          borderBottomWidth: hairline
        </Text>
      </View>
    </Element>
  );
}

const styles = StyleSheet.create({
  sampleLine: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    alignItems: 'center',
    gap: 20,
    paddingVertical: 8,
    paddingHorizontal: 4,
  },
  shapeCard: {
    alignSelf: 'stretch',
    padding: 16,
    gap: 4,
    borderRadius: radius.medium,
  },
  border: {
    borderWidth: 1,
  },
  square: {
    width: 64,
    height: 64,
    borderRadius: 24,
  },
  curveContinuous: {
    borderCurve: 'continuous',
  },
  curveCircular: {
    borderCurve: 'circular',
  },
  circle: {
    width: 44,
    height: 44,
    borderRadius: 22,
    alignItems: 'center',
    justifyContent: 'center',
  },
  shadowBox: {
    width: 72,
    height: 56,
    borderRadius: radius.small,
    alignItems: 'center',
    justifyContent: 'center',
  },
  shadowProps: {
    shadowColor: '#000000',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.25,
    shadowRadius: 8,
  },
  boxShadowOutset: {
    boxShadow: '0 4px 12px rgba(0, 0, 0, 0.3)',
  },
  boxShadowSpread: {
    boxShadow: '0 0 0 4px rgba(255, 75, 31, 0.6)',
  },
  boxShadowInset: {
    boxShadow: 'inset 0 2px 8px rgba(0, 0, 0, 0.4)',
  },
  card: {
    alignSelf: 'stretch',
    flexDirection: 'row',
    gap: 12,
    padding: 12,
    marginBottom: 8,
    borderRadius: radius.medium,
  },
  // boxShadow draws on both platforms; elevation as well would draw a second shadow on Android.
  elevated: {
    boxShadow: '0 2px 6px rgba(0, 0, 0, 0.18)',
  },
  pressed: {
    opacity: 0.85,
  },
  cardPhoto: {
    width: 72,
    height: 88,
    borderRadius: radius.small,
  },
  cardText: {
    flex: 1,
    gap: 4,
    alignItems: 'flex-start',
  },
  listBox: {
    alignSelf: 'stretch',
    borderTopWidth: StyleSheet.hairlineWidth,
  },
  listRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    paddingVertical: 12,
    paddingHorizontal: 4,
    borderBottomWidth: StyleSheet.hairlineWidth,
  },
  listText: {
    flex: 1,
  },
  avatar: {
    width: 40,
    height: 40,
    borderRadius: 20,
  },
  // The chevron points forward, so it turns around in right to left.
  chevron: {
    transform: [{ scaleX: I18nManager.isRTL ? -1 : 1 }],
  },
  groupedList: {
    alignSelf: 'stretch',
    paddingHorizontal: 12,
    borderRadius: radius.medium,
  },
  groupHeader: {
    paddingTop: 16,
    paddingBottom: 6,
    paddingHorizontal: 16,
  },
  groupFooter: {
    paddingTop: 6,
    paddingBottom: 8,
    paddingHorizontal: 16,
  },
  groupRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    minHeight: 48,
    paddingHorizontal: 16,
  },
  groupFirst: {
    borderTopLeftRadius: radius.small,
    borderTopRightRadius: radius.small,
  },
  groupLast: {
    borderBottomLeftRadius: radius.small,
    borderBottomRightRadius: radius.small,
  },
  groupSeparator: {
    position: 'absolute',
    bottom: 0,
    start: 48,
    end: 0,
    height: StyleSheet.hairlineWidth,
  },
  hairline: {
    alignSelf: 'stretch',
    height: StyleSheet.hairlineWidth,
    marginVertical: 8,
  },
  dividerRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 16,
    height: 24,
  },
  vertical: {
    width: StyleSheet.hairlineWidth,
    alignSelf: 'stretch',
  },
  thick: {
    alignSelf: 'stretch',
    height: 4,
    borderRadius: 2,
  },
  borderDivider: {
    alignSelf: 'stretch',
    paddingVertical: 8,
    borderBottomWidth: StyleSheet.hairlineWidth,
  },
});

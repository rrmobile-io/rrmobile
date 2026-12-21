import React, { useMemo, useRef, useState } from 'react';
import {
  FlatList,
  Image,
  LayoutAnimation,
  Modal,
  Platform,
  Pressable,
  StyleProp,
  StyleSheet,
  Text,
  TextInput,
  View,
  ViewStyle,
} from 'react-native';
import { BlurTargetView, type BlurTint, BlurView } from 'expo-blur';
import Slider from '@react-native-community/slider';
import { Ionicons } from '@expo/vector-icons';
import { productImage } from '../../../data/demoImages';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { Caption, Element, Readout } from '../../components/Element';
import { DemoButton } from './parts';

// Rows SRF-11, SRF-52, SRF-53 and SRF-54: dimmed layers, parts that open and close, empty
// states and blurred materials.

// MARK: SRF-11

export function DimmedLayers() {
  const colors = useColors();
  const [modalShown, setModalShown] = useState(false);
  return (
    <Element
      id="SRF-11"
      title="A dimmed layer"
      note="A black View at 40% laid over content, and the dimming behind a transparent Modal, which the app draws itself."
    >
      <Caption>Over content</Caption>
      <View
        style={[
          styles.dimHost,
          { backgroundColor: colors.surfaceContainerHigh },
        ]}
      >
        <Text style={[type.titleMedium, { color: colors.onSurface }]}>
          Order RR-10482
        </Text>
        <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
          Two items, arriving on Tuesday.
        </Text>
        <View testID="SRF-11-over-content" style={styles.dim} />
      </View>
      <Caption>Over a photo</Caption>
      <View style={styles.photoHost}>
        <Image
          source={{ uri: productImage(6, 'b') }}
          style={[styles.photo, { backgroundColor: colors.surfaceVariant }]}
        />
        <View testID="SRF-11-over-photo" style={styles.dim}>
          <Text style={[type.titleMedium, styles.onDim]}>New season</Text>
        </View>
      </View>
      <Caption>Behind a transparent Modal</Caption>
      <DemoButton
        testID="SRF-11-open"
        label="Open the modal"
        onPress={() => setModalShown(true)}
      />
      <Modal
        transparent
        visible={modalShown}
        animationType="fade"
        statusBarTranslucent
        navigationBarTranslucent
        onRequestClose={() => setModalShown(false)}
      >
        <Pressable
          testID="SRF-11-modal-scrim"
          accessibilityLabel="Close"
          onPress={() => setModalShown(false)}
          style={styles.modalScrim}
        >
          <View
            style={[
              styles.modalCard,
              { backgroundColor: colors.surfaceContainerLowest },
            ]}
          >
            <Text style={[type.titleLarge, { color: colors.onSurface }]}>
              A transparent modal
            </Text>
            <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
              The dim layer behind this card is a View the app draws. Tap it to
              close.
            </Text>
            <DemoButton
              testID="SRF-11-modal-close"
              label="Close"
              filled
              onPress={() => setModalShown(false)}
            />
          </View>
        </Pressable>
      </Modal>
    </Element>
  );
}

// MARK: SRF-52

function Disclosure({
  testID,
  title,
  initiallyOpen,
  children,
}: {
  testID: string;
  title: string;
  initiallyOpen: boolean;
  children: React.ReactNode;
}) {
  const colors = useColors();
  const [open, setOpen] = useState(initiallyOpen);
  return (
    <View testID={testID} style={styles.disclosure}>
      <Pressable
        testID={`${testID}-header`}
        accessibilityRole="button"
        accessibilityState={{ expanded: open }}
        onPress={() => {
          // The next layout change animates: the part below slides open or closed.
          LayoutAnimation.configureNext(LayoutAnimation.Presets.easeInEaseOut);
          setOpen(value => !value);
        }}
        style={styles.disclosureHeader}
      >
        <Text
          style={[type.bodyLarge, styles.fill, { color: colors.onSurface }]}
        >
          {title}
        </Text>
        <Ionicons
          name={open ? 'chevron-down' : 'chevron-forward'}
          size={18}
          color={colors.onSurfaceVariant}
        />
      </Pressable>
      {open ? <View style={styles.disclosureBody}>{children}</View> : null}
    </View>
  );
}

type TreeNode = { name: string; children?: TreeNode[] };

const tree: TreeNode[] = [
  {
    name: 'Women',
    children: [
      { name: 'Dresses', children: [{ name: 'Midi' }, { name: 'Maxi' }] },
      { name: 'Knitwear' },
    ],
  },
  { name: 'Men', children: [{ name: 'Shirts' }, { name: 'Trousers' }] },
  { name: 'Sale' },
];

function TreeBranch({ node, path }: { node: TreeNode; path: string }) {
  const colors = useColors();
  const testID = `SRF-52-tree-${path}`;
  if (!node.children) {
    return (
      <View testID={testID} style={styles.leaf}>
        <Ionicons
          name="pricetag-outline"
          size={16}
          color={colors.onSurfaceVariant}
        />
        <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
          {node.name}
        </Text>
      </View>
    );
  }
  return (
    <Disclosure testID={testID} title={node.name} initiallyOpen={false}>
      {node.children.map(child => (
        <TreeBranch
          key={child.name}
          node={child}
          path={`${path}-${child.name.toLowerCase()}`}
        />
      ))}
    </Disclosure>
  );
}

export function DisclosureGroups() {
  const colors = useColors();
  const body = (text: string) => (
    <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
      {text}
    </Text>
  );
  return (
    <Element
      id="SRF-52"
      title="DisclosureGroup and OutlineGroup"
      note="A Pressable opens a part under its row, animated with LayoutAnimation. A part that is closed is not mounted."
    >
      <Caption>Open</Caption>
      <Disclosure testID="SRF-52-open" title="Details and care" initiallyOpen>
        {body('100% linen. Wash cold, dry flat.')}
      </Disclosure>
      <Caption>Closed</Caption>
      <Disclosure
        testID="SRF-52-closed"
        title="Delivery and returns"
        initiallyOpen={false}
      >
        {body('Free delivery over $100. Returns within 30 days.')}
      </Disclosure>
      <Caption>One inside another</Caption>
      <Disclosure testID="SRF-52-nested" title="Size guide" initiallyOpen>
        <Disclosure
          testID="SRF-52-nested-inner"
          title="Tops"
          initiallyOpen={false}
        >
          {body('S 36, M 38, L 40')}
        </Disclosure>
      </Disclosure>
      <Caption>A tree: one disclosure for each branch</Caption>
      <View testID="SRF-52-tree" style={styles.fullWidth}>
        {tree.map(node => (
          <TreeBranch
            key={node.name}
            node={node}
            path={node.name.toLowerCase()}
          />
        ))}
      </View>
    </Element>
  );
}

// MARK: SRF-53

const searchable = [
  'Linen Button Midi',
  'Gradient Aviators',
  'Canvas Weekender',
  'Merino Crew Knit',
  'Pleated Wide Trousers',
];

export function EmptyStates() {
  const colors = useColors();
  const [taps, setTaps] = useState(0);
  const [query, setQuery] = useState('velvet');
  const results = useMemo(
    () =>
      searchable.filter(name =>
        name.toLowerCase().includes(query.trim().toLowerCase()),
      ),
    [query],
  );

  const emptyBox = [
    styles.empty,
    { backgroundColor: colors.surfaceContainerLow },
  ];

  return (
    <Element
      id="SRF-53"
      title="ContentUnavailableView"
      note="A FlatList with no rows shows its ListEmptyComponent."
    >
      <Caption>No rows: an icon, a text and a button</Caption>
      <FlatList
        testID="SRF-53-empty"
        style={styles.fullWidth}
        scrollEnabled={false}
        data={[] as string[]}
        renderItem={() => null}
        ListEmptyComponent={
          <View style={emptyBox}>
            <Ionicons
              name="cube-outline"
              size={40}
              color={colors.onSurfaceVariant}
            />
            <Text style={[type.titleMedium, { color: colors.onSurface }]}>
              No orders yet
            </Text>
            <Text
              style={[
                type.bodyMedium,
                styles.centerText,
                { color: colors.onSurfaceVariant },
              ]}
            >
              When you place an order, it shows up here.
            </Text>
            <DemoButton
              testID="SRF-53-action"
              label="Start shopping"
              filled
              onPress={() => setTaps(count => count + 1)}
            />
          </View>
        }
      />
      <Readout testID="SRF-53-taps">{`taps: ${taps}`}</Readout>
      <Caption>A search with no results</Caption>
      <TextInput
        testID="SRF-53-search-field"
        value={query}
        onChangeText={setQuery}
        placeholder="Search the shop"
        placeholderTextColor={colors.onSurfaceVariant}
        autoCorrect={false}
        style={[
          type.bodyLarge,
          styles.search,
          {
            color: colors.onSurface,
            backgroundColor: colors.surfaceContainerHigh,
          },
        ]}
      />
      <FlatList
        testID="SRF-53-search"
        style={styles.fullWidth}
        scrollEnabled={false}
        data={results}
        keyExtractor={name => name}
        renderItem={({ item }) => (
          <Text
            style={[type.bodyLarge, styles.result, { color: colors.onSurface }]}
          >
            {item}
          </Text>
        )}
        ListEmptyComponent={
          <View style={emptyBox}>
            <Ionicons name="search" size={40} color={colors.onSurfaceVariant} />
            <Text style={[type.titleMedium, { color: colors.onSurface }]}>
              {`No results for “${query}”`}
            </Text>
            <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
              Check the spelling or try a new search.
            </Text>
          </View>
        }
      />
    </Element>
  );
}

// MARK: SRF-54

// Every tint of expo-blur. Both platforms take them all.
const tints: readonly BlurTint[] = [
  'default',
  'extraLight',
  'light',
  'dark',
  'regular',
  'prominent',
  'systemUltraThinMaterial',
  'systemThinMaterial',
  'systemMaterial',
  'systemThickMaterial',
  'systemChromeMaterial',
  'systemUltraThinMaterialLight',
  'systemThinMaterialLight',
  'systemMaterialLight',
  'systemThickMaterialLight',
  'systemChromeMaterialLight',
  'systemUltraThinMaterialDark',
  'systemThinMaterialDark',
  'systemMaterialDark',
  'systemThickMaterialDark',
  'systemChromeMaterialDark',
];

/**
 * A photo with a BlurView over it. On Android, expo-blur blurs only what is inside a
 * BlurTargetView, and only with a blur method set; with none, it lays the tint's color on the
 * photo and blurs nothing. The BlurView sits beside the target, never inside it. On iOS the
 * target is a plain View and the blur is the system's.
 */
function BlurredPhoto({
  photo,
  hostStyle,
  children,
  ...blur
}: React.ComponentProps<typeof BlurView> & {
  photo: string | undefined;
  hostStyle: StyleProp<ViewStyle>;
}) {
  const target = useRef<React.ComponentRef<typeof View>>(null);
  return (
    <View style={hostStyle}>
      <BlurTargetView ref={target} style={StyleSheet.absoluteFill}>
        <Image source={{ uri: photo }} style={StyleSheet.absoluteFill} />
      </BlurTargetView>
      <BlurView {...blur} blurTarget={target} blurMethod="dimezisBlurView">
        {children}
      </BlurView>
    </View>
  );
}

export function Materials() {
  const colors = useColors();
  const [amount, setAmount] = useState(50);
  const photo = productImage(9, 'a');
  return (
    <Element
      id="SRF-54"
      title="Materials"
      note={
        Platform.OS === 'ios'
          ? 'BlurView blurs what is behind it. expo-blur draws it with a UIVisualEffectView, in a view of its own, with the children above it. expo-blur has no VibrancyView.'
          : "BlurView blurs what is behind it. expo-blur draws it with Dimezis's BlurView, which blurs a BlurTargetView beside it and lays the tint's color on top. expo-blur has no VibrancyView."
      }
    >
      <Caption>{`Every tint on ${Platform.OS}, over a photo`}</Caption>
      <View testID="SRF-54-types" style={styles.tiles}>
        {tints.map(tint => (
          <BlurredPhoto
            key={tint}
            photo={photo}
            hostStyle={styles.tile}
            style={styles.tileBlur}
            testID={`SRF-54-${tint}`}
            tint={tint}
            intensity={50}
          >
            <Text numberOfLines={1} style={[type.labelSmall, styles.tileLabel]}>
              {tint}
            </Text>
          </BlurredPhoto>
        ))}
      </View>
      <Caption>{`intensity: ${amount}`}</Caption>
      <BlurredPhoto
        photo={photo}
        hostStyle={styles.amountHost}
        style={styles.amountBlur}
        testID="SRF-54-amount-blur"
        tint="light"
        intensity={amount}
      />
      <Slider
        testID="SRF-54-amount"
        style={styles.slider}
        minimumValue={0}
        maximumValue={100}
        step={1}
        value={amount}
        onValueChange={setAmount}
        minimumTrackTintColor={colors.primary}
      />
      <Caption>
        No VibrancyView in expo-blur: a label on a BlurView instead
      </Caption>
      <BlurredPhoto
        photo={photo}
        hostStyle={styles.amountHost}
        style={styles.vibrancy}
        testID="SRF-54-label-blur"
        tint="dark"
        intensity={60}
      >
        <Text style={[type.headlineSmall, styles.vibrantText]}>
          Label on a blur
        </Text>
      </BlurredPhoto>
    </Element>
  );
}

const styles = StyleSheet.create({
  fill: {
    flex: 1,
  },
  fullWidth: {
    alignSelf: 'stretch',
  },
  dimHost: {
    alignSelf: 'stretch',
    padding: 16,
    gap: 4,
    borderRadius: radius.medium,
    overflow: 'hidden',
  },
  dim: {
    ...StyleSheet.absoluteFill,
    backgroundColor: 'rgba(0, 0, 0, 0.4)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  photoHost: {
    alignSelf: 'stretch',
    height: 160,
    borderRadius: radius.medium,
    overflow: 'hidden',
  },
  photo: {
    width: '100%',
    height: '100%',
  },
  onDim: {
    color: '#FFFFFF',
  },
  modalScrim: {
    flex: 1,
    backgroundColor: 'rgba(0, 0, 0, 0.4)',
    alignItems: 'center',
    justifyContent: 'center',
    padding: 32,
  },
  modalCard: {
    alignSelf: 'stretch',
    padding: 24,
    gap: 12,
    alignItems: 'flex-start',
    borderRadius: radius.large,
  },
  disclosure: {
    alignSelf: 'stretch',
  },
  disclosureHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: 8,
    gap: 8,
  },
  disclosureBody: {
    paddingStart: 16,
    paddingBottom: 8,
  },
  leaf: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    paddingVertical: 6,
  },
  empty: {
    alignItems: 'center',
    gap: 8,
    paddingVertical: 20,
    paddingHorizontal: 16,
    borderRadius: radius.medium,
  },
  centerText: {
    textAlign: 'center',
  },
  search: {
    alignSelf: 'stretch',
    paddingHorizontal: 12,
    paddingVertical: 10,
    borderRadius: radius.small,
    marginBottom: 8,
  },
  result: {
    paddingVertical: 8,
  },
  tiles: {
    alignSelf: 'stretch',
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 6,
  },
  tile: {
    width: '31%',
    height: 72,
    borderRadius: radius.small,
    overflow: 'hidden',
    justifyContent: 'flex-end',
  },
  tileBlur: {
    height: 36,
    justifyContent: 'center',
    paddingHorizontal: 6,
  },
  tileLabel: {
    color: '#FFFFFF',
    textShadowColor: 'rgba(0, 0, 0, 0.6)',
    textShadowRadius: 2,
  },
  amountHost: {
    alignSelf: 'stretch',
    height: 120,
    borderRadius: radius.medium,
    overflow: 'hidden',
    justifyContent: 'center',
  },
  amountBlur: {
    ...StyleSheet.absoluteFill,
    // Only the right half is blurred, so the photo shows as it is beside it.
    left: '50%',
  },
  slider: {
    alignSelf: 'stretch',
  },
  vibrancy: {
    ...StyleSheet.absoluteFill,
    alignItems: 'center',
    justifyContent: 'center',
  },
  vibrantText: {
    color: '#FFFFFF',
  },
});

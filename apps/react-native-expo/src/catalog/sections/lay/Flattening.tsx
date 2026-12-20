import React, { useState } from 'react';
import {
  Platform,
  StyleSheet,
  Switch,
  Text,
  View,
  ViewProps,
} from 'react-native';
import Slider from '@react-native-community/slider';
import {
  androidMapsKeyIsSet,
  AppleMapView,
  GoogleMapView,
  zoomForSpan,
} from '../../../config/maps';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { monospace, type } from '../../../theme/type';
import { Caption, Element, Readout } from '../../components/Element';
import { Block } from '../srf/parts';

// Rows LAY-R01 to LAY-R06: what Fabric does to the native tree. Fabric makes no native view for
// a View that only lays out its children; it "flattens" it away, and its children are placed in
// the nearest view that was kept. These rows put each case in a box of its own that is always
// kept (a testID and collapsable={false}), with a Text inside that has a testID too. A recording
// then settles each case: if a View between the box and the Text is in the recording, it was
// kept; if the Text sits right in the box, it was flattened.

/** A box that is always a native view, around one case, with the case's name above it. */
function Case({
  testID,
  label,
  children,
}: {
  testID: string;
  label: string;
  children: React.ReactNode;
}) {
  const colors = useColors();
  return (
    <>
      <Caption>{label}</Caption>
      <View
        testID={testID}
        collapsable={false}
        style={[styles.case, { borderColor: colors.outlineVariant }]}
      >
        {children}
      </View>
    </>
  );
}

/** The Text at the bottom of a case, which names the case so a replay shows it too. */
function CaseText({ testID, children }: { testID: string; children: string }) {
  const colors = useColors();
  return (
    <Text
      testID={testID}
      style={[monospace, styles.caseText, { color: colors.onSurface }]}
    >
      {children}
    </Text>
  );
}

/**
 * Three levels of View with only layout props around a Text. `level` gives each level the
 * same extra props, such as a testID or collapsable={false}; `middle` gives the middle one only.
 */
function ThreeLevels({
  name,
  text,
  level,
  middle,
}: {
  name: string;
  text: string;
  level?: (depth: 'outer' | 'middle' | 'inner') => ViewProps;
  middle?: ViewProps;
}) {
  return (
    <View {...level?.('outer')} style={styles.outer}>
      <View {...level?.('middle')} {...middle} style={styles.middle}>
        <View {...level?.('inner')} style={styles.inner}>
          <CaseText testID={`${name}-text`}>{text}</CaseText>
        </View>
      </View>
    </View>
  );
}

// MARK: LAY-R01

export function FlattenedAway() {
  return (
    <Element
      id="LAY-R01"
      title="A view flattened away"
      note="Three levels of View with only layout props (padding, flex) around a Text, then the same tree with a testID, a nativeID or collapsable={false} on each level. Each case is labeled; the recording shows which levels Fabric kept."
    >
      <Case
        testID="LAY-R01-layout"
        label="Only layout props: expected to flatten"
      >
        <ThreeLevels name="LAY-R01-layout" text="only layout props" />
      </Case>
      <Case testID="LAY-R01-testid" label="A testID on each level">
        <ThreeLevels
          name="LAY-R01-testid"
          text="testID on each level"
          level={depth => ({ testID: `LAY-R01-testid-${depth}` })}
        />
      </Case>
      <Case testID="LAY-R01-nativeid" label="A nativeID on each level">
        <ThreeLevels
          name="LAY-R01-nativeid"
          text="nativeID on each level"
          level={depth => ({ nativeID: `LAY-R01-nativeid-${depth}` })}
        />
      </Case>
      <Case
        testID="LAY-R01-collapsable"
        label="collapsable={false} on each level"
      >
        <ThreeLevels
          name="LAY-R01-collapsable"
          text="collapsable false on each level"
          level={() => ({ collapsable: false })}
        />
      </Case>
    </Element>
  );
}

// MARK: LAY-R02

export function NotCollapsable() {
  return (
    <Element
      id="LAY-R02"
      title="The same subtree with collapsable={false}"
      note="The tree of LAY-R01 with collapsable={false} on each View and nothing else: each one is to be a native view."
    >
      <Case
        testID="LAY-R02-tree"
        label="collapsable={false} on the outer, middle and inner View"
      >
        <ThreeLevels
          name="LAY-R02"
          text="three kept Views"
          level={() => ({ collapsable: false })}
        />
      </Case>
    </Element>
  );
}

// MARK: LAY-R03

export function WithNativeID() {
  return (
    <Element
      id="LAY-R03"
      title="A view with nativeID"
      note="The tree of LAY-R01 with nativeID on the middle View only. The outer and inner Views are to flatten away; the middle one is to stay."
    >
      <Case testID="LAY-R03-tree" label="nativeID on the middle View only">
        <ThreeLevels
          name="LAY-R03"
          text="nativeID on the middle View"
          middle={{ nativeID: 'LAY-R03-middle' }}
        />
      </Case>
    </Element>
  );
}

// MARK: LAY-R04

type KeepCase = { key: string; label: string; props: ViewProps };

export function PropsThatKeep() {
  const colors = useColors();
  const [layouts, setLayouts] = useState(0);
  const cases: KeepCase[] = [
    {
      key: 'layout',
      label: 'only padding (the control: expected to flatten)',
      props: {},
    },
    {
      key: 'background',
      label: 'backgroundColor',
      props: { style: { backgroundColor: colors.accentContainer } },
    },
    {
      key: 'opacity',
      label: 'opacity: 0.99',
      props: { style: { opacity: 0.99 } },
    },
    {
      key: 'transform',
      label: 'transform: translateX 4',
      props: { style: { transform: [{ translateX: 4 }] } },
    },
    {
      key: 'testid',
      label: 'testID',
      props: { testID: 'LAY-R04-testid-view' },
    },
    {
      key: 'nativeid',
      label: 'nativeID',
      props: { nativeID: 'LAY-R04-nativeid-view' },
    },
    { key: 'accessible', label: 'accessible', props: { accessible: true } },
    {
      key: 'pointer-events',
      label: 'pointerEvents: box-none',
      props: { pointerEvents: 'box-none' },
    },
    { key: 'z-index', label: 'zIndex: 1', props: { style: { zIndex: 1 } } },
    {
      key: 'border',
      label: 'a border: borderWidth 1',
      props: { style: { borderWidth: 1, borderColor: colors.outline } },
    },
    {
      key: 'on-layout',
      label: 'onLayout',
      props: { onLayout: () => setLayouts(count => count + 1) },
    },
    {
      key: 'collapsable',
      label: 'collapsable={false}',
      props: { collapsable: false },
    },
  ];
  return (
    <Element
      id="LAY-R04"
      title="Props that keep a view"
      note="One View for each prop, with nothing else but padding. The recording shows which ones Fabric keeps as a native view."
    >
      {cases.map(item => {
        const { style, ...rest } = item.props;
        return (
          <Case
            key={item.key}
            testID={`LAY-R04-${item.key}`}
            label={item.label}
          >
            <View {...rest} style={[styles.keepView, style]}>
              <CaseText testID={`LAY-R04-${item.key}-text`}>
                {item.label}
              </CaseText>
            </View>
          </Case>
        );
      })}
      <Readout testID="LAY-R04-layouts">{`onLayout calls: ${layouts}`}</Readout>
    </Element>
  );
}

// MARK: LAY-R05

export function DisplayContents() {
  const colors = useColors();
  return (
    <Element
      id="LAY-R05"
      title="display: contents"
      note="A View with display contents takes no box of its own: its children lay out in its parent, and its own background is not drawn."
    >
      <Case
        testID="LAY-R05-plain"
        label="A row: A, then B and C inside display contents, then D"
      >
        <View style={styles.contentsRow}>
          <Block label="A" />
          <View testID="LAY-R05-contents" style={styles.contents}>
            <Block label="B" tone="accent" />
            <Block label="C" tone="accent" />
          </View>
          <Block label="D" tone="strong" />
        </View>
      </Case>
      <Case
        testID="LAY-R05-background"
        label="The same with a red background and padding on it, which are not drawn"
      >
        <View style={styles.contentsRow}>
          <Block label="A" />
          <View
            testID="LAY-R05-contents-background"
            style={[
              styles.contents,
              styles.contentsBackground,
              { borderColor: colors.error },
            ]}
          >
            <Block label="B" tone="accent" />
            <Block label="C" tone="accent" />
          </View>
          <Block label="D" tone="strong" />
        </View>
      </Case>
    </Element>
  );
}

// MARK: LAY-R06

/** A component of the app's own that adds nothing to the native tree. */
function PassThrough({ children }: { children: React.ReactNode }) {
  return <>{children}</>;
}

/** A component of the app's own that adds a View with layout props only. */
function Padded({ children }: { children: React.ReactNode }) {
  return <View style={styles.paddedWrapper}>{children}</View>;
}

/** Three flattened Views inside two components of the app's own, around one native control. */
function Wrapped({ children }: { children: React.ReactNode }) {
  return (
    <PassThrough>
      <Padded>
        <View style={styles.outer}>
          <View style={styles.middle}>
            <View style={styles.inner}>{children}</View>
          </View>
        </View>
      </Padded>
    </PassThrough>
  );
}

// The shop's store on Harbour Street, about 0.02 degrees across.
const mapCamera = {
  coordinates: { latitude: 37.7955, longitude: -122.3937 },
  zoom: zoomForSpan(0.02),
};

export function NativeInsideWrappers() {
  const colors = useColors();
  const [value, setValue] = useState(0.4);
  const [on, setOn] = useState(true);
  const mapAllowed = Platform.OS === 'ios' || androidMapsKeyIsSet;
  return (
    <Element
      id="LAY-R06"
      title="A native component inside a JS-only one"
      note="Each control sits in three flattened Views inside two components of the app's own. Its native parent is to be the nearest view that was kept: the labeled box."
    >
      <Case
        testID="LAY-R06-slider"
        label="A Slider: its native parent is to be LAY-R06-slider"
      >
        <Wrapped>
          <Slider
            testID="LAY-R06-slider-control"
            style={styles.slider}
            value={value}
            onValueChange={setValue}
            minimumTrackTintColor={colors.primary}
          />
        </Wrapped>
      </Case>
      <Case
        testID="LAY-R06-switch"
        label="A Switch: its native parent is to be LAY-R06-switch"
      >
        <Wrapped>
          <Switch
            testID="LAY-R06-switch-control"
            value={on}
            onValueChange={setOn}
          />
        </Wrapped>
      </Case>
      <Case
        testID="LAY-R06-map"
        label="A map view: its native parent is to be LAY-R06-map"
      >
        <Wrapped>
          {mapAllowed && Platform.OS === 'ios' ? (
            <AppleMapView
              testID="LAY-R06-map-control"
              style={styles.map}
              cameraPosition={mapCamera}
            />
          ) : mapAllowed ? (
            <GoogleMapView
              testID="LAY-R06-map-control"
              style={styles.map}
              cameraPosition={mapCamera}
            />
          ) : (
            <View
              testID="LAY-R06-map-no-key"
              style={[
                styles.noKey,
                { backgroundColor: colors.surfaceContainerHigh },
              ]}
            >
              <Text style={[type.titleSmall, { color: colors.onSurface }]}>
                No map key
              </Text>
              <Text
                style={[type.bodySmall, { color: colors.onSurfaceVariant }]}
              >
                Google's map needs a key on Android. Set GOOGLE_MAPS_API_KEY and
                androidMapsKeyIsSet to show it here.
              </Text>
            </View>
          )}
        </Wrapped>
      </Case>
    </Element>
  );
}

const styles = StyleSheet.create({
  case: {
    alignSelf: 'stretch',
    borderWidth: 1,
    borderStyle: 'dashed',
    borderRadius: radius.extraSmall,
  },
  caseText: {
    fontSize: 13,
  },
  outer: {
    padding: 8,
  },
  middle: {
    flex: 1,
    padding: 4,
  },
  inner: {
    paddingHorizontal: 4,
  },
  keepView: {
    padding: 8,
  },
  contentsRow: {
    flexDirection: 'row',
    gap: 8,
    padding: 8,
  },
  contents: {
    display: 'contents',
  },
  contentsBackground: {
    backgroundColor: '#E53935',
    padding: 12,
    borderWidth: 2,
  },
  paddedWrapper: {
    paddingVertical: 2,
  },
  slider: {
    alignSelf: 'stretch',
  },
  map: {
    height: 140,
    borderRadius: radius.small,
  },
  noKey: {
    height: 140,
    padding: 16,
    gap: 4,
    justifyContent: 'center',
    borderRadius: radius.small,
  },
});

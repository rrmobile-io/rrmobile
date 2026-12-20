import React, { useState } from 'react';
import { Modal, StyleSheet, Switch, Text, View } from 'react-native';
import { FlashList } from '@shopify/flash-list';
import { WebView } from 'react-native-webview';
import { RRBlock, RRIgnore, RRMask } from '../../../sdk/Markers';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { monospace, type } from '../../../theme/type';
import { Caption, Element, Readout } from '../../components/Element';
import { DemoButton } from '../srf/parts';
import { Field, StatusLine } from './Controls';

// Rows SDK-R01 to SDK-R03: the markers React Native adds, and the identifiers a recording takes
// from testID and nativeID.

// MARK: SDK-R01

export function BlockAndIgnore() {
  const colors = useColors();
  const [code, setCode] = useState('4417');
  return (
    <Element
      id="SDK-R01"
      title="Block and ignore"
      note="RRBlock records a placeholder in place of everything inside it. RRIgnore records the field inside, but not what is typed into it."
    >
      <Caption>A card inside RRBlock</Caption>
      <RRBlock
        testID="SDK-R01-block"
        style={[styles.card, { backgroundColor: colors.surfaceContainerHigh }]}
      >
        <Text style={[type.titleMedium, { color: colors.onSurface }]}>
          Gift card
        </Text>
        <Text style={[monospace, { color: colors.onSurface }]}>
          DEMO-0000-1111-2222
        </Text>
        <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
          Balance $50.00, made up for the demo
        </Text>
      </RRBlock>
      <Caption>A field inside RRIgnore</Caption>
      <RRIgnore testID="SDK-R01-ignore" style={styles.full}>
        <Field
          testID="SDK-R01-ignored-field"
          value={code}
          onChangeText={setCode}
          placeholder="Door code"
        />
      </RRIgnore>
      <StatusLine />
    </Element>
  );
}

// MARK: SDK-R02

export function Identifiers() {
  const colors = useColors();
  const views: {
    key: string;
    label: string;
    testID?: string;
    nativeID?: string;
  }[] = [
    { key: 'test', label: 'testID only', testID: 'SDK-R02-test-id' },
    { key: 'native', label: 'nativeID only', nativeID: 'SDK-R02-native-id' },
    {
      key: 'both',
      label: 'both, with different values',
      testID: 'SDK-R02-both-test',
      nativeID: 'SDK-R02-both-native',
    },
    { key: 'neither', label: 'neither' },
  ];
  return (
    <Element
      id="SDK-R02"
      title="Identifiers from testID and nativeID"
      note="testID becomes the accessibility identifier on iOS and a view tag on Android; nativeID is React Native's own. Each box has a background, so none is flattened away."
    >
      {views.map(view => (
        <View
          key={view.key}
          testID={view.testID}
          nativeID={view.nativeID}
          style={[
            styles.idBox,
            { backgroundColor: colors.surfaceContainerHigh },
          ]}
        >
          <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
            {view.label}
          </Text>
          <Readout>
            {`testID: ${view.testID ?? 'none'} · nativeID: ${
              view.nativeID ?? 'none'
            }`}
          </Readout>
        </View>
      ))}
    </Element>
  );
}

// MARK: SDK-R03

const cells = Array.from({ length: 30 }, (_, index) => index);

// A page of the app's own, so the web view needs no network.
const page = `<!DOCTYPE html>
<html><head><meta name="viewport" content="width=device-width, initial-scale=1">
<style>body{font-family:-apple-system,Roboto,sans-serif;margin:12px;color:#121212;background:#FAF7F2}</style>
</head><body><h3>Order 1042</h3><p>Masked by the marker around this web view.</p></body></html>`;

function MarkedCell({ index }: { index: number }) {
  const colors = useColors();
  const content = (
    <View style={styles.cell}>
      <Text style={[type.bodyMedium, styles.fill, { color: colors.onSurface }]}>
        {`Row ${index + 1}`}
      </Text>
      <Text style={[type.labelSmall, { color: colors.onSurfaceVariant }]}>
        {index % 3 === 0 ? 'in RRMask' : 'no marker'}
      </Text>
    </View>
  );
  // Every third cell carries a marker, so recycled cells move between marked and not.
  return index % 3 === 0 ? (
    <RRMask testID={`SDK-R03-cell-${index}`}>{content}</RRMask>
  ) : (
    content
  );
}

export function MarkersWhereTreeChanges() {
  const colors = useColors();
  const [on, setOn] = useState(true);
  const [modalShown, setModalShown] = useState(false);
  return (
    <Element
      id="SDK-R03"
      title="Markers where the tree changes"
      note="RRMask in the places where React Native's native tree is not the tree of components: around a View that would be flattened, around a native control, in recycled cells, in a Modal's own window and around a WebView."
    >
      <Caption>
        Around a View with only layout props, which would be flattened
      </Caption>
      <RRMask testID="SDK-R03-flattened" style={styles.full}>
        <View style={styles.layoutOnly}>
          <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
            A text in a View that is flattened away
          </Text>
        </View>
      </RRMask>
      <Caption>Around a native control</Caption>
      <RRMask testID="SDK-R03-control">
        <Switch testID="SDK-R03-switch" value={on} onValueChange={setOn} />
      </RRMask>
      <Caption>
        In every third cell of a FlashList, which recycles its cells
      </Caption>
      <View
        testID="SDK-R03-list"
        style={[styles.list, { backgroundColor: colors.surfaceContainerLow }]}
      >
        <FlashList
          data={cells}
          nestedScrollEnabled
          keyExtractor={cell => String(cell)}
          renderItem={({ item }) => <MarkedCell index={item} />}
        />
      </View>
      <Caption>Inside a Modal, which opens a window of its own</Caption>
      <DemoButton
        testID="SDK-R03-modal-open"
        label="Open the modal"
        onPress={() => setModalShown(true)}
      />
      <Modal
        visible={modalShown}
        animationType="slide"
        presentationStyle="pageSheet"
        onRequestClose={() => setModalShown(false)}
      >
        <View style={[styles.modal, { backgroundColor: colors.background }]}>
          <RRMask
            testID="SDK-R03-modal"
            style={[
              styles.card,
              { backgroundColor: colors.surfaceContainerHigh },
            ]}
          >
            <Text style={[type.titleMedium, { color: colors.onSurface }]}>
              In the Modal's window
            </Text>
            <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
              This card is inside RRMask.
            </Text>
          </RRMask>
          <DemoButton
            testID="SDK-R03-modal-close"
            label="Close"
            filled
            onPress={() => setModalShown(false)}
          />
        </View>
      </Modal>
      <Caption>Around a WebView</Caption>
      <RRMask
        testID="SDK-R03-web"
        style={[styles.web, { borderColor: colors.outline }]}
      >
        <WebView
          testID="SDK-R03-web-view"
          originWhitelist={['about:*']}
          source={{ html: page }}
          scrollEnabled={false}
        />
      </RRMask>
    </Element>
  );
}

const styles = StyleSheet.create({
  fill: {
    flex: 1,
  },
  full: {
    alignSelf: 'stretch',
  },
  card: {
    alignSelf: 'stretch',
    gap: 4,
    padding: 16,
    borderRadius: radius.medium,
  },
  idBox: {
    alignSelf: 'stretch',
    padding: 12,
    marginBottom: 8,
    borderRadius: radius.small,
  },
  layoutOnly: {
    padding: 8,
  },
  list: {
    alignSelf: 'stretch',
    height: 220,
    borderRadius: radius.medium,
    overflow: 'hidden',
  },
  cell: {
    flexDirection: 'row',
    alignItems: 'center',
    height: 44,
    paddingHorizontal: 16,
  },
  modal: {
    flex: 1,
    gap: 16,
    padding: 24,
    alignItems: 'flex-start',
  },
  web: {
    alignSelf: 'stretch',
    height: 140,
    borderWidth: 1,
    borderRadius: radius.small,
    overflow: 'hidden',
  },
});

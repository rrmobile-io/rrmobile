import React, { useLayoutEffect, useState } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import type { CatalogDemo } from '../../sections';
import { Readout } from '../../components/Element';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { DemoButton, LabeledSwitch } from '../scr/kit';
import { createValue, ScreenBody, useDemoNavigation } from '../nav/parts';

// The screens that rows of section OVL open: the native sheet of OVL-06, and the native stack's
// presentations of OVL-53.

// MARK: OVL-06

function NativeSheet() {
  const navigation = useDemoNavigation();
  const colors = useColors();
  useLayoutEffect(() => {
    navigation.setOptions({
      sheetAllowedDetents: [0.25, 0.5, 0.9],
      sheetGrabberVisible: true,
      sheetCornerRadius: 24,
      sheetInitialDetentIndex: 0,
      sheetLargestUndimmedDetentIndex: 'none',
    });
  }, [navigation]);
  return (
    <View
      testID="OVL-06-native-screen"
      style={[styles.sheet, { backgroundColor: colors.surfaceContainerLow }]}
    >
      <Text style={[type.titleLarge, { color: colors.onSurface }]}>
        A native sheet
      </Text>
      <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
        The native stack's formSheet, with sheetAllowedDetents of 25%, 50% and
        90% and the grabber on top. Drag it to a detent, or down to close it.
      </Text>
      <DemoButton
        testID="OVL-06-native-close"
        title="Close"
        onPress={() => navigation.goBack()}
      />
    </View>
  );
}

// MARK: OVL-53

function PresentedScreen({
  id,
  presentation,
}: {
  id: string;
  presentation: string;
}) {
  const navigation = useDemoNavigation();
  return (
    <ScreenBody
      testID={`${id}-screen`}
      note={`A native-stack screen with presentation ${presentation}.`}
      rows={20}
    >
      <DemoButton
        testID={`${id}-close`}
        title="Close"
        onPress={() => navigation.goBack()}
      />
    </ScreenBody>
  );
}

function ModalScreen() {
  return <PresentedScreen id="OVL-53-modal" presentation="modal" />;
}

function ContainedModalScreen() {
  return (
    <PresentedScreen id="OVL-53-contained" presentation="containedModal" />
  );
}

function FullScreenModalScreen() {
  return <PresentedScreen id="OVL-53-full" presentation="fullScreenModal" />;
}

function TransparentModalScreen() {
  const navigation = useDemoNavigation();
  const colors = useColors();
  return (
    <View
      testID="OVL-53-transparent-screen"
      style={[styles.scrim, { backgroundColor: colors.scrim }]}
    >
      <Pressable
        testID="OVL-53-transparent-outside"
        accessibilityLabel="Close"
        style={StyleSheet.absoluteFill}
        onPress={() => navigation.goBack()}
      />
      <View
        testID="OVL-53-transparent-card"
        style={[styles.card, { backgroundColor: colors.surfaceContainerHigh }]}
      >
        <Text style={[type.titleLarge, { color: colors.onSurface }]}>
          transparentModal
        </Text>
        <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
          The screen under this one stays on screen, dimmed by this screen's own
          background. A tap outside the card closes it.
        </Text>
        <DemoButton
          testID="OVL-53-transparent-close"
          title="Close"
          onPress={() => navigation.goBack()}
        />
      </View>
    </View>
  );
}

/** The answer of the sheet with Cancel and Done, which its row shows. */
export const sheetAnswer = createValue('none');

function SheetBarButton({ answer, bold }: { answer: string; bold?: boolean }) {
  const navigation = useDemoNavigation();
  const colors = useColors();
  return (
    <Pressable
      testID={`OVL-53-sheet-${answer.toLowerCase()}`}
      accessibilityRole="button"
      hitSlop={8}
      onPress={() => {
        sheetAnswer.set(answer);
        navigation.goBack();
      }}
    >
      <Text
        style={[
          bold ? type.titleSmall : type.bodyLarge,
          { color: colors.accent },
        ]}
      >
        {answer}
      </Text>
    </Pressable>
  );
}

const renderCancel = () => <SheetBarButton answer="Cancel" />;
const renderDone = () => <SheetBarButton answer="Done" bold />;

function AddressSheet() {
  const navigation = useDemoNavigation();
  const [standard, setStandard] = useState(true);
  useLayoutEffect(() => {
    navigation.setOptions({
      title: 'New address',
      headerLeft: renderCancel,
      headerRight: renderDone,
    });
  }, [navigation]);
  return (
    <ScreenBody
      testID="OVL-53-sheet-screen"
      note="A modal sheet with Cancel at the start of its bar and Done at the end. Each closes the sheet and tells the row which one was tapped."
      rows={0}
    >
      <LabeledSwitch
        testID="OVL-53-sheet-standard"
        label="Use as my standard address"
        value={standard}
        onValueChange={setStandard}
      />
      <Readout>{`standard address: ${standard ? 'yes' : 'no'}`}</Readout>
    </ScreenBody>
  );
}

export const ovlDemos: Record<string, CatalogDemo> = {
  'OVL-06-native': {
    title: 'A native sheet',
    screen: NativeSheet,
    presentation: 'formSheet',
    headerShown: false,
  },
  'OVL-53-modal': {
    title: 'modal',
    screen: ModalScreen,
    presentation: 'modal',
  },
  'OVL-53-transparent': {
    title: 'transparentModal',
    screen: TransparentModalScreen,
    presentation: 'transparentModal',
    headerShown: false,
  },
  'OVL-53-contained': {
    title: 'containedModal',
    screen: ContainedModalScreen,
    presentation: 'containedModal',
  },
  'OVL-53-full': {
    title: 'fullScreenModal',
    screen: FullScreenModalScreen,
    presentation: 'fullScreenModal',
  },
  'OVL-53-sheet': {
    title: 'New address',
    screen: AddressSheet,
    presentation: 'modal',
  },
};

const styles = StyleSheet.create({
  sheet: {
    flex: 1,
    padding: 24,
    gap: 12,
    alignItems: 'flex-start',
  },
  scrim: {
    flex: 1,
    justifyContent: 'center',
    padding: 32,
  },
  card: {
    padding: 24,
    gap: 12,
    borderRadius: radius.large,
    alignItems: 'flex-start',
  },
});

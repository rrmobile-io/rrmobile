import React, { useCallback, useRef, useState } from 'react';
import {
  Alert,
  Modal,
  Platform,
  Pressable,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { Image } from 'expo-image';
import { MenuAction, MenuView } from '@react-native-menu/menu';
import BottomSheet, {
  BottomSheetBackdrop,
  BottomSheetBackdropProps,
  BottomSheetModal,
  BottomSheetView,
} from '@gorhom/bottom-sheet';
import {
  Caption,
  Element,
  OtherPlatformOnly,
  Readout,
  SampleRow,
} from '../../components/Element';
import { productImage } from '../../../data/demoImages';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import {
  Choice,
  DemoButton,
  LabeledSwitch,
  OpenDemo,
  products,
} from '../scr/kit';

// Rows OVL-01 to OVL-07: alerts, modals, a popup, menus and sheets.

// MARK: OVL-01

export function Alerts() {
  const [answer, setAnswer] = useState('none');
  return (
    <Element
      id="OVL-01"
      title="alert"
      note="Alert.alert opens the platform's alert. Android has no button styles, shows at most three buttons, and can be closed by a tap outside when it is cancelable. The prompt is iOS only."
    >
      <SampleRow>
        <DemoButton
          testID="OVL-01-one"
          title="One button"
          onPress={() =>
            Alert.alert('Order placed', 'A title, a message and one button.', [
              { text: 'OK', onPress: () => setAnswer('OK') },
            ])
          }
        />
        <DemoButton
          testID="OVL-01-two"
          title="Two buttons"
          onPress={() =>
            Alert.alert(
              'Remove this item?',
              'One button has the destructive style and one the cancel style.',
              [
                {
                  text: 'Cancel',
                  style: 'cancel',
                  onPress: () => setAnswer('Cancel'),
                },
                {
                  text: 'Remove',
                  style: 'destructive',
                  onPress: () => setAnswer('Remove'),
                },
              ],
            )
          }
        />
        <DemoButton
          testID="OVL-01-three"
          title="Three buttons"
          onPress={() =>
            Alert.alert('You have unsaved changes', undefined, [
              { text: 'Save', onPress: () => setAnswer('Save') },
              {
                text: 'Discard',
                style: 'destructive',
                onPress: () => setAnswer('Discard'),
              },
              {
                text: 'Keep editing',
                style: 'cancel',
                onPress: () => setAnswer('Keep editing'),
              },
            ])
          }
        />
        <DemoButton
          testID="OVL-01-cancelable"
          title="Cancelable"
          onPress={() =>
            Alert.alert(
              'Leave the checkout?',
              'On Android a tap outside this alert closes it.',
              [{ text: 'Leave', onPress: () => setAnswer('Leave') }],
              {
                cancelable: true,
                onDismiss: () => setAnswer('dismissed outside'),
              },
            )
          }
        />
      </SampleRow>
      <Caption>Alert.prompt, with plain and with secure text</Caption>
      {Platform.OS === 'ios' ? (
        <SampleRow>
          <DemoButton
            testID="OVL-01-prompt"
            title="Name a list"
            onPress={() =>
              Alert.prompt(
                'Name this list',
                'An alert can hold a text field.',
                [
                  {
                    text: 'Cancel',
                    style: 'cancel',
                    onPress: () => setAnswer('Cancel'),
                  },
                  {
                    text: 'Save',
                    onPress: (text?: string) =>
                      setAnswer(`Save, "${text ?? ''}"`),
                  },
                ],
                'plain-text',
                'Weekend',
              )
            }
          />
          <DemoButton
            testID="OVL-01-secure"
            title="A secure field"
            onPress={() =>
              Alert.prompt(
                'Confirm the order',
                'Type the code from the made-up text message.',
                (text: string) =>
                  setAnswer(`Confirm, ${text.length} characters`),
                'secure-text',
              )
            }
          />
        </SampleRow>
      ) : (
        <OtherPlatformOnly platform="iOS" />
      )}
      <Readout testID="OVL-01-result">{`last answer: ${answer}`}</Readout>
    </Element>
  );
}

// MARK: OVL-02

const modalAnimations = ['none', 'slide', 'fade'] as const;
const modalLooks = ['Opaque', 'Transparent', 'backdropColor'] as const;

export function Dialogs() {
  const colors = useColors();
  const [animation, setAnimation] =
    useState<(typeof modalAnimations)[number]>('slide');
  const [look, setLook] = useState<(typeof modalLooks)[number]>('Transparent');
  const [statusBar, setStatusBar] = useState(true);
  const [navigationBar, setNavigationBar] = useState(true);
  const [visible, setVisible] = useState(false);
  const [closedBy, setClosedBy] = useState('not yet');

  const transparent = look === 'Transparent';
  return (
    <Element
      id="OVL-02"
      title="Dialog"
      note="Modal holds content of the app's own. Android opens it in a dialog window; iOS presents a view controller. The back button on Android calls onRequestClose."
    >
      <Caption>animationType</Caption>
      <Choice
        testID="OVL-02-animation"
        options={modalAnimations}
        value={animation}
        onChange={setAnimation}
      />
      <Caption>transparent, or a backdropColor</Caption>
      <Choice
        testID="OVL-02-look"
        options={modalLooks}
        value={look}
        onChange={setLook}
      />
      {Platform.OS === 'android' ? (
        <>
          <LabeledSwitch
            testID="OVL-02-status-bar"
            label="statusBarTranslucent"
            value={statusBar}
            onValueChange={setStatusBar}
          />
          <LabeledSwitch
            testID="OVL-02-navigation-bar"
            label="navigationBarTranslucent"
            value={navigationBar}
            onValueChange={setNavigationBar}
          />
        </>
      ) : null}
      <DemoButton
        testID="OVL-02-open"
        title="Open the Modal"
        filled
        onPress={() => setVisible(true)}
      />
      <Readout testID="OVL-02-result">{`closed by: ${closedBy}`}</Readout>
      <Modal
        testID="OVL-02-modal"
        visible={visible}
        animationType={animation}
        transparent={transparent}
        backdropColor={
          look === 'backdropColor' ? colors.accentContainer : undefined
        }
        statusBarTranslucent={statusBar}
        // The navigation bar can be translucent only when the status bar is.
        navigationBarTranslucent={statusBar && navigationBar}
        onRequestClose={() => {
          setVisible(false);
          setClosedBy('onRequestClose');
        }}
      >
        <View
          style={[
            styles.modalRoot,
            transparent && { backgroundColor: colors.scrim },
          ]}
        >
          <View
            testID="OVL-02-card"
            style={[
              styles.modalCard,
              { backgroundColor: colors.surfaceContainerHigh },
            ]}
          >
            <Text style={[type.headlineSmall, { color: colors.onSurface }]}>
              20% off outerwear
            </Text>
            <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
              {`A Modal with animationType ${animation}, ${look.toLowerCase()}.`}
            </Text>
            <DemoButton
              testID="OVL-02-close"
              title="Close"
              onPress={() => {
                setVisible(false);
                setClosedBy('the Close button');
              }}
            />
          </View>
        </View>
      </Modal>
    </Element>
  );
}

// MARK: OVL-03

const sizes = [
  ['S', '86 to 91 cm'],
  ['M', '94 to 99 cm'],
  ['L', '102 to 107 cm'],
];

export function Popups() {
  const colors = useColors();
  const anchor = useRef<React.ComponentRef<typeof View>>(null);
  const [frame, setFrame] = useState<{
    x: number;
    y: number;
    height: number;
  }>();

  const open = () =>
    anchor.current?.measureInWindow((x, y, _width, height) =>
      setFrame({ x, y, height }),
    );

  return (
    <Element
      id="OVL-03"
      title="Popup"
      note="A small panel beside the button it opened from: measureInWindow gives the button's place, and a transparent Modal draws the panel there. A tap outside closes it."
    >
      <View ref={anchor} collapsable={false}>
        <DemoButton testID="OVL-03-open" title="Size guide" onPress={open} />
      </View>
      <Modal
        testID="OVL-03-modal"
        visible={frame !== undefined}
        transparent
        animationType="fade"
        // The Modal covers the whole window, so it uses the same coordinates as measureInWindow.
        statusBarTranslucent
        navigationBarTranslucent
        onRequestClose={() => setFrame(undefined)}
      >
        <Pressable
          testID="OVL-03-outside"
          style={styles.fill}
          onPress={() => setFrame(undefined)}
        >
          {frame ? (
            <View
              testID="OVL-03-panel"
              style={[
                styles.popup,
                {
                  left: frame.x,
                  top: frame.y + frame.height + 6,
                  backgroundColor: colors.surfaceContainerHighest,
                },
              ]}
            >
              <Text style={[type.titleMedium, { color: colors.onSurface }]}>
                Size guide
              </Text>
              {sizes.map(([size, chest]) => (
                <View key={size} style={styles.sizeRow}>
                  <Text style={[type.labelLarge, { color: colors.onSurface }]}>
                    {size}
                  </Text>
                  <Text
                    style={[
                      type.bodyMedium,
                      { color: colors.onSurfaceVariant },
                    ]}
                  >
                    {chest}
                  </Text>
                </View>
              ))}
            </View>
          ) : null}
        </Pressable>
      </Modal>
    </Element>
  );
}

// MARK: OVL-04

const ios = Platform.OS === 'ios';

const itemActions: MenuAction[] = [
  {
    id: 'Share',
    title: 'Share',
    image: ios ? 'square.and.arrow.up' : 'ic_menu_share',
  },
  {
    id: 'Save for later',
    title: 'Save for later',
    image: ios ? 'heart' : 'btn_star_big_off',
  },
  {
    id: 'move',
    title: 'Move to',
    displayInline: true,
    subactions: [
      {
        id: 'Wish list',
        title: 'Wish list',
        image: ios ? 'list.star' : 'ic_menu_agenda',
      },
      {
        id: 'Gift list',
        title: 'Gift list',
        image: ios ? 'gift' : 'ic_menu_send',
      },
    ],
  },
  {
    id: 'more',
    title: 'More',
    image: ios ? 'ellipsis' : 'ic_menu_more',
    subactions: [
      { id: 'Report a problem', title: 'Report a problem' },
      {
        id: 'Copy the link',
        title: 'Copy the link',
        subtitle: 'A made-up link',
      },
    ],
  },
  {
    id: 'Archive',
    title: 'Archive (turned off)',
    attributes: { disabled: true },
  },
  {
    id: 'Remove',
    title: 'Remove',
    image: ios ? 'trash' : 'ic_menu_delete',
    attributes: { destructive: true },
  },
];

const cardActions: MenuAction[] = [
  {
    id: 'Open',
    title: 'Open',
    image: ios ? 'arrow.up.forward.square' : 'ic_menu_view',
  },
  {
    id: 'Save for later',
    title: 'Save for later',
    image: ios ? 'heart' : 'btn_star_big_off',
  },
  {
    id: 'Remove',
    title: 'Remove',
    image: ios ? 'trash' : 'ic_menu_delete',
    attributes: { destructive: true },
  },
];

export function Menus() {
  const colors = useColors();
  const [last, setLast] = useState('none');
  const uri = productImage(7);
  return (
    <Element
      id="OVL-04"
      title="Menu, contextMenu"
      note="MenuView from @react-native-menu/menu: a UIMenu on iOS and a PopupMenu on Android. The menu is native: nothing in it is a React Native view."
    >
      <Caption>
        A menu with icons, an inline group, a submenu, a turned-off item and a
        destructive one
      </Caption>
      <MenuView
        testID="OVL-04-menu"
        title="Item actions"
        actions={itemActions}
        onPressAction={({ nativeEvent }) => setLast(nativeEvent.event)}
      >
        <View
          style={[styles.menuButton, { borderColor: colors.outline }]}
          collapsable={false}
        >
          <Text style={[type.labelLarge, { color: colors.onSurface }]}>
            Item actions ⋯
          </Text>
        </View>
      </MenuView>
      <Caption>
        A context menu: touch and hold the card (shouldOpenOnLongPress)
      </Caption>
      <MenuView
        testID="OVL-04-context"
        style={styles.stretch}
        shouldOpenOnLongPress
        actions={cardActions}
        onPressAction={({ nativeEvent }) => setLast(nativeEvent.event)}
      >
        <View
          collapsable={false}
          style={[styles.card, { backgroundColor: colors.surfaceContainer }]}
        >
          {uri ? <Image source={{ uri }} style={styles.cardImage} /> : null}
          <View>
            <Text style={[type.titleSmall, { color: colors.onSurface }]}>
              {products[6].name}
            </Text>
            <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
              {products[6].brand}
            </Text>
          </View>
        </View>
      </MenuView>
      <Readout testID="OVL-04-result">{`last action: ${last}`}</Readout>
    </Element>
  );
}

// MARK: OVL-05

const sorts = ['Newest', 'Price', 'Rating'] as const;

export function MenuState() {
  const colors = useColors();
  const [inStock, setInStock] = useState(true);
  const [onSale, setOnSale] = useState(false);
  const [sort, setSort] = useState<(typeof sorts)[number]>('Newest');

  const actions: MenuAction[] = [
    {
      id: 'show',
      title: 'Show',
      displayInline: true,
      subactions: [
        {
          id: 'in-stock',
          title: 'In stock only',
          state: inStock ? 'on' : 'off',
          attributes: { keepsMenuPresented: true },
        },
        {
          id: 'on-sale',
          title: 'On sale',
          state: onSale ? 'on' : 'off',
          attributes: { keepsMenuPresented: true },
        },
      ],
    },
    {
      id: 'sort',
      title: 'Sort by',
      displayInline: true,
      subactions: sorts.map(option => ({
        id: `sort-${option}`,
        title: option,
        state: option === sort ? 'on' : 'off',
      })),
    },
  ];

  const checked = [inStock && 'In stock only', onSale && 'On sale'].filter(
    Boolean,
  );
  return (
    <Element
      id="OVL-05"
      title="State inside a menu"
      note="Items with a state draw a check mark beside what is on and what is picked. On iOS 16 and later the checkable items keep the menu open while they change."
    >
      <MenuView
        testID="OVL-05-menu"
        actions={actions}
        onPressAction={({ nativeEvent }) => {
          const id = nativeEvent.event;
          if (id === 'in-stock') {
            setInStock(current => !current);
          } else if (id === 'on-sale') {
            setOnSale(current => !current);
          } else if (id.startsWith('sort-')) {
            setSort(id.slice(5) as (typeof sorts)[number]);
          }
        }}
      >
        <View
          collapsable={false}
          style={[styles.menuButton, { borderColor: colors.outline }]}
        >
          <Text style={[type.labelLarge, { color: colors.onSurface }]}>
            Filter and sort ⋯
          </Text>
        </View>
      </MenuView>
      <Readout testID="OVL-05-result">{`checked: ${
        checked.length ? checked.join(', ') : 'none'
      } · sort: ${sort}`}</Readout>
    </Element>
  );
}

// MARK: OVL-06

const renderBackdrop = (props: BottomSheetBackdropProps) => (
  <BottomSheetBackdrop {...props} appearsOnIndex={0} disappearsOnIndex={-1} />
);

const snapPoints = ['25%', '50%', '90%'];
const detentNames = ['25%', '50%', '90%'];

export function ModalSheets() {
  const colors = useColors();
  const sheet = useRef<BottomSheetModal>(null);
  const [index, setIndex] = useState(-1);
  const [dismissals, setDismissals] = useState(0);
  const onDismiss = useCallback(() => {
    setIndex(-1);
    setDismissals(current => current + 1);
  }, []);
  return (
    <Element
      id="OVL-06"
      title="ModalBottomSheet"
      note="BottomSheetModal from @gorhom/bottom-sheet draws its sheet in React Native views, over the screen, not in a window of its own. The native stack's formSheet is a real sheet: a UISheetPresentationController on iOS, a BottomSheetBehavior on Android."
    >
      <DemoButton
        testID="OVL-06-open"
        title="Open the sheet at 25%"
        onPress={() => sheet.current?.present()}
      />
      <Readout testID="OVL-06-result">{`at: ${
        index < 0 ? 'closed' : detentNames[index]
      } · dismissed: ${dismissals}`}</Readout>
      <OpenDemo
        id="OVL-06-native"
        title="A native sheet with detents and a grabber"
      />
      <BottomSheetModal
        ref={sheet}
        snapPoints={snapPoints}
        enableDynamicSizing={false}
        enablePanDownToClose
        backdropComponent={renderBackdrop}
        onChange={setIndex}
        onDismiss={onDismiss}
        backgroundStyle={{ backgroundColor: colors.surfaceContainerLow }}
        handleIndicatorStyle={{ backgroundColor: colors.outline }}
      >
        <BottomSheetView testID="OVL-06-sheet" style={styles.sheetContent}>
          <Text style={[type.titleLarge, { color: colors.onSurface }]}>
            A sheet
          </Text>
          <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
            Drag it by its handle to 25%, 50% or 90%, or down to close it. A tap
            on the dimmed screen closes it too.
          </Text>
          <SampleRow>
            <DemoButton
              testID="OVL-06-expand"
              title="To 90%"
              onPress={() => sheet.current?.snapToIndex(2)}
            />
            <DemoButton
              testID="OVL-06-close"
              title="Close"
              onPress={() => sheet.current?.dismiss()}
            />
          </SampleRow>
        </BottomSheetView>
      </BottomSheetModal>
    </Element>
  );
}

// MARK: OVL-07

const peekSnapPoints = [72, '92%'];

export function StandardSheet() {
  const colors = useColors();
  const sheet = useRef<BottomSheet>(null);
  const [taps, setTaps] = useState(0);
  const [index, setIndex] = useState(0);
  return (
    <Element
      id="OVL-07"
      title="BottomSheetScaffold, BottomSheet"
      note="A BottomSheet that peeks over this frame and opens to its full height. The content behind it still works: tap the counter while the sheet is open."
    >
      <View
        testID="OVL-07-frame"
        style={[
          styles.sheetFrame,
          {
            borderColor: colors.outlineVariant,
            backgroundColor: colors.surfaceContainerLowest,
          },
        ]}
      >
        <View style={styles.behind}>
          <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
            The content behind the sheet.
          </Text>
          <DemoButton
            testID="OVL-07-count"
            title="Count a tap"
            onPress={() => setTaps(current => current + 1)}
          />
          <Readout testID="OVL-07-taps">{`taps: ${taps}`}</Readout>
        </View>
        <BottomSheet
          ref={sheet}
          index={0}
          snapPoints={peekSnapPoints}
          enableDynamicSizing={false}
          onChange={setIndex}
          backgroundStyle={{ backgroundColor: colors.surfaceContainerHigh }}
          handleIndicatorStyle={{ backgroundColor: colors.outline }}
        >
          <BottomSheetView testID="OVL-07-sheet" style={styles.sheetContent}>
            <Text style={[type.titleMedium, { color: colors.onSurface }]}>
              {`Your bag · ${index === 0 ? 'peeking' : 'open'}`}
            </Text>
            <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
              Two items, $148.00. Drag the handle down to let it peek again.
            </Text>
            <SampleRow>
              <DemoButton
                testID="OVL-07-expand"
                title="Open"
                onPress={() => sheet.current?.expand()}
              />
              <DemoButton
                testID="OVL-07-collapse"
                title="Peek"
                onPress={() => sheet.current?.collapse()}
              />
            </SampleRow>
          </BottomSheetView>
        </BottomSheet>
      </View>
    </Element>
  );
}

const styles = StyleSheet.create({
  fill: {
    flex: 1,
  },
  stretch: {
    alignSelf: 'stretch',
  },
  modalRoot: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    padding: 32,
  },
  modalCard: {
    alignSelf: 'stretch',
    padding: 24,
    gap: 12,
    borderRadius: radius.large,
    alignItems: 'flex-start',
  },
  popup: {
    position: 'absolute',
    width: 240,
    padding: 16,
    gap: 8,
    borderRadius: radius.medium,
    elevation: 6,
    shadowColor: '#000000',
    shadowOpacity: 0.2,
    shadowRadius: 10,
    shadowOffset: { width: 0, height: 4 },
  },
  sizeRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
  },
  menuButton: {
    minHeight: 40,
    paddingHorizontal: 16,
    justifyContent: 'center',
    borderWidth: 1,
    borderRadius: radius.small,
  },
  card: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    padding: 12,
    borderRadius: radius.medium,
  },
  cardImage: {
    width: 56,
    height: 56,
    borderRadius: radius.small,
  },
  sheetContent: {
    paddingHorizontal: 24,
    paddingVertical: 12,
    gap: 12,
  },
  sheetFrame: {
    alignSelf: 'stretch',
    height: 320,
    borderWidth: 1,
    borderRadius: radius.small,
    overflow: 'hidden',
  },
  behind: {
    padding: 16,
    gap: 10,
    alignItems: 'flex-start',
  },
});

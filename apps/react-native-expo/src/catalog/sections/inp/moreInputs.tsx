import React, { useRef, useState } from 'react';
import {
  InputAccessoryView,
  Platform,
  Pressable,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { FlashList } from '@shopify/flash-list';
import { KeyboardToolbar } from 'react-native-keyboard-controller';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import {
  Caption,
  Element,
  OtherPlatformOnly,
  Readout,
} from '../../components/Element';
import { useToolbarSwitch } from './toolbar';
import { ButtonRow, Field, FieldLabel, FieldRef, SmallButton } from './ui';

// Rows INP-51 to INP-53, INP-R01 and INP-R02 of the Text input section.

// MARK: - INP-51

const careText =
  'Hand wash cold with like colours. Do not tumble dry. Dry flat in the shade and iron on the ' +
  'reverse while the cloth is still damp. Store folded, never on a hanger, so the knit keeps ' +
  'its shape. Wash inside out to keep the colour. Use a mild detergent with no bleach and no ' +
  'softener. Remove pills with a fabric comb, never with a razor. Air the garment between ' +
  'wears; it needs washing less often than you think.';

export function TextEditors() {
  return (
    <Element
      id="INP-51"
      title="TextEditor"
      note="A multi-line field of a fixed height. With scrollEnabled false, iOS stops scrolling inside it; the text runs on past the frame."
    >
      <Caption>A fixed height, scrolling inside</Caption>
      <Field
        testID="INP-51-scrolling"
        multiline
        textAlignVertical="top"
        defaultValue={careText}
        style={styles.editor}
      />
      <Caption>scrollEnabled false</Caption>
      <Field
        testID="INP-51-not-scrolling"
        multiline
        scrollEnabled={false}
        textAlignVertical="top"
        defaultValue={careText}
        style={styles.editor}
      />
    </Element>
  );
}

// MARK: - INP-52

const accessoryID = 'INP-52-accessory';

/** iOS's own InputAccessoryView: a bar of the app's own views, shared by two fields. */
function AccessoryViewFields() {
  const colors = useColors();
  const first = useRef<FieldRef>(null);
  const second = useRef<FieldRef>(null);
  const [current, setCurrent] = useState<'first' | 'second' | null>(null);
  const button = (testID: string, title: string, onPress: () => void) => (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      hitSlop={8}
      onPress={onPress}
    >
      <Text style={[type.labelLarge, { color: colors.primary }]}>{title}</Text>
    </Pressable>
  );
  return (
    <>
      <Field
        ref={first}
        testID="INP-52-accessory-first"
        placeholder="Gift message"
        inputAccessoryViewID={accessoryID}
        onFocus={() => setCurrent('first')}
      />
      <Field
        ref={second}
        testID="INP-52-accessory-second"
        placeholder="Signed by"
        inputAccessoryViewID={accessoryID}
        onFocus={() => setCurrent('second')}
      />
      <InputAccessoryView
        nativeID={accessoryID}
        backgroundColor={colors.surfaceContainerHigh}
      >
        <View testID="INP-52-accessory-bar" style={styles.accessoryBar}>
          {button('INP-52-accessory-previous', 'Previous', () =>
            first.current?.focus(),
          )}
          {button('INP-52-accessory-next', 'Next', () =>
            second.current?.focus(),
          )}
          <Text
            style={[
              type.labelMedium,
              styles.accessoryTitle,
              { color: colors.onSurfaceVariant },
            ]}
          >
            {current === 'second' ? 'Signature' : 'Message'}
          </Text>
          {button('INP-52-accessory-done', 'Done', () => {
            first.current?.blur();
            second.current?.blur();
          })}
        </View>
      </InputAccessoryView>
    </>
  );
}

export function KeyboardToolbarRow() {
  const showToolbar = useToolbarSwitch();
  return (
    <Element
      id="INP-52"
      title="The keyboard's toolbar"
      note="KeyboardToolbar of react-native-keyboard-controller works on both platforms: a bar with Previous, Next and Done rides on the keyboard while one of the first two fields has the focus. InputAccessoryView, below them, is iOS only."
    >
      <Caption>KeyboardToolbar, shared by two fields</Caption>
      <KeyboardToolbar.Group testID="INP-52-group" style={styles.group}>
        <Field
          testID="INP-52-name"
          placeholder="Recipient"
          onFocus={() => showToolbar(true)}
          onBlur={() => showToolbar(false)}
        />
        <Field
          testID="INP-52-amount"
          placeholder="0.00"
          keyboardType="decimal-pad"
          onFocus={() => showToolbar(true)}
          onBlur={() => showToolbar(false)}
        />
      </KeyboardToolbar.Group>
      <Caption>
        iOS: InputAccessoryView, shared through inputAccessoryViewID
      </Caption>
      {Platform.OS === 'ios' ? (
        <AccessoryViewFields />
      ) : (
        <OtherPlatformOnly platform="iOS" />
      )}
    </Element>
  );
}

// MARK: - INP-53

export function SystemTextServices() {
  return (
    <Element
      id="INP-53"
      title="System text services"
      note="spellCheck, smartInsertDelete and dataDetectorTypes are iOS only. Press and hold a word in any field for the system's edit menu."
    >
      <Caption>spellCheck true and false</Caption>
      <Field
        testID="INP-53-spellcheck-on"
        spellCheck
        defaultValue="Teh fabirc is sofft"
      />
      <Field
        testID="INP-53-spellcheck-off"
        spellCheck={false}
        defaultValue="Teh fabirc is sofft"
      />
      <Caption>autoCorrect true and false</Caption>
      <Field
        testID="INP-53-autocorrect-on"
        autoCorrect
        placeholder="Type a misspelt word"
      />
      <Field
        testID="INP-53-autocorrect-off"
        autoCorrect={false}
        placeholder="Corrections are off"
      />
      <Caption>
        smartInsertDelete false: no spaces added around pasted words
      </Caption>
      <Field
        testID="INP-53-smart-insert-off"
        smartInsertDelete={false}
        defaultValue="Paste a word between these"
      />
      <Caption>dataDetectorTypes on a field that cannot be edited</Caption>
      <Field
        testID="INP-53-data-detectors"
        multiline
        editable={false}
        dataDetectorTypes={['phoneNumber', 'link', 'address']}
        defaultValue="Call +1 555 0142, read https://example.com/help or visit 1 Example Street, Brightwater."
      />
      <Caption>The system's edit menu, on a long press</Caption>
      <Field
        testID="INP-53-edit-menu"
        defaultValue="Hold a word: cut, copy, paste and more"
      />
    </Element>
  );
}

// MARK: - INP-R01

export function ValuesSetByTheApp() {
  const uncontrolled = useRef<FieldRef>(null);
  const [value, setValue] = useState('Typed or set');
  const [lastChange, setLastChange] = useState('Starts here');
  return (
    <Element
      id="INP-R01"
      title="Values set by the app"
      note="The app changes these fields without a key being pressed. clear() empties the native field without telling JavaScript, so its readout keeps the old text."
    >
      <Caption>A controlled field: value</Caption>
      <Field
        testID="INP-R01-controlled"
        value={value}
        onChangeText={setValue}
      />
      <ButtonRow>
        <SmallButton
          testID="INP-R01-set"
          title="Set the value"
          onPress={() => setValue('Set by the app')}
        />
        <SmallButton
          testID="INP-R01-append"
          title="Add a word"
          onPress={() => setValue(current => `${current} more`)}
        />
        <SmallButton
          testID="INP-R01-empty"
          title="Empty it"
          onPress={() => setValue('')}
        />
      </ButtonRow>
      <Readout testID="INP-R01-controlled-value">{`value: “${value}”`}</Readout>
      <Caption>
        An uncontrolled field: defaultValue, cleared through its ref
      </Caption>
      <Field
        ref={uncontrolled}
        testID="INP-R01-uncontrolled"
        defaultValue="Starts here"
        onChangeText={setLastChange}
      />
      <SmallButton
        testID="INP-R01-clear"
        title="clear()"
        onPress={() => uncontrolled.current?.clear()}
      />
      <Readout testID="INP-R01-uncontrolled-value">{`last onChangeText: “${lastChange}”`}</Readout>
      <Caption>Side by side: a defaultValue field and a controlled one</Caption>
      <View style={styles.sideBySide}>
        <View style={styles.half}>
          <FieldLabel>defaultValue</FieldLabel>
          <Field testID="INP-R01-side-default" defaultValue="Set once" />
        </View>
        <View style={styles.half}>
          <FieldLabel>value</FieldLabel>
          <Field
            testID="INP-R01-side-controlled"
            value={value}
            onChangeText={setValue}
          />
        </View>
      </View>
    </Element>
  );
}

// MARK: - INP-R02

const rowCount = 200;
const initialNotes = Array.from({ length: rowCount }, (_, index) =>
  index % 10 === 0 ? `Note of row ${index + 1}` : '',
);

export function InputsInRecycledCells() {
  const colors = useColors();
  const [notes, setNotes] = useState(initialNotes);
  return (
    <Element
      id="INP-R02"
      title="Inputs in recycled cells"
      note="200 rows with a field each, in a FlashList. The typed text is kept in the row's data. After a scroll, a recycled cell's field shows another row's value and testID."
    >
      <View
        testID="INP-R02-box"
        style={[styles.listBox, { borderColor: colors.outlineVariant }]}
      >
        <FlashList
          testID="INP-R02-list"
          nestedScrollEnabled
          keyboardShouldPersistTaps="handled"
          data={notes}
          keyExtractor={(_, index) => String(index)}
          renderItem={({ item, index }) => (
            <View
              testID={`INP-R02-row-${index + 1}`}
              style={[
                styles.listRow,
                { borderBottomColor: colors.outlineVariant },
              ]}
            >
              <Text
                style={[
                  type.labelMedium,
                  styles.rowLabel,
                  { color: colors.onSurfaceVariant },
                ]}
              >
                {`Row ${index + 1}`}
              </Text>
              <Field
                testID={`INP-R02-field-${index + 1}`}
                placeholder="Add a note"
                value={item}
                onChangeText={text =>
                  setNotes(current =>
                    current.map((note, at) => (at === index ? text : note)),
                  )
                }
                style={styles.rowField}
              />
            </View>
          )}
        />
      </View>
      <Readout testID="INP-R02-filled">{`rows with a note: ${
        notes.filter(note => note !== '').length
      }`}</Readout>
    </Element>
  );
}

const styles = StyleSheet.create({
  editor: {
    height: 120,
  },
  group: {
    alignSelf: 'stretch',
    gap: 4,
  },
  accessoryBar: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 20,
    paddingHorizontal: 16,
    paddingVertical: 10,
  },
  accessoryTitle: {
    flex: 1,
    textAlign: 'center',
  },
  sideBySide: {
    alignSelf: 'stretch',
    flexDirection: 'row',
    gap: 8,
  },
  half: {
    flex: 1,
    gap: 4,
  },
  listBox: {
    alignSelf: 'stretch',
    height: 320,
    borderWidth: 1,
    borderRadius: radius.medium,
    overflow: 'hidden',
  },
  listRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    paddingHorizontal: 12,
    paddingVertical: 6,
    borderBottomWidth: StyleSheet.hairlineWidth,
  },
  rowLabel: {
    width: 64,
  },
  rowField: {
    flex: 1,
    paddingVertical: 6,
  },
});

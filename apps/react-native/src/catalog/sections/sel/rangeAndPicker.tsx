import React, { useState } from 'react';
import { Platform, StyleSheet } from 'react-native';
import { Picker } from '@react-native-picker/picker';
import { useColors } from '../../../settings/Settings';
import { Caption, Element, Readout } from '../../components/Element';
import { Range, RangeSlider } from './RangeSlider';

// Rows SEL-05 and SEL-51 of the Selection controls section: a range slider of the app's own and
// the community Picker.

// MARK: - SEL-05

export function RangeSliders() {
  const [price, setPrice] = useState<Range>({ low: 40, high: 160 });
  const [sizes, setSizes] = useState<Range>({ low: 38, high: 42 });
  return (
    <Element
      id="SEL-05"
      title="RangeSlider"
      note="React Native has no range slider. This one is two thumbs moved by react-native-gesture-handler and Reanimated on the UI thread."
    >
      <Caption>A price range, in steps of 5</Caption>
      <RangeSlider
        testID="SEL-05-price"
        accessibilityLabel="Price"
        min={0}
        max={300}
        step={5}
        initial={price}
        onChange={setPrice}
      />
      <Readout testID="SEL-05-price-value">{`$${price.low} to $${price.high}`}</Readout>
      <Caption>Shoe sizes, in steps of 1</Caption>
      <RangeSlider
        testID="SEL-05-sizes"
        accessibilityLabel="Sizes"
        min={36}
        max={44}
        step={1}
        initial={sizes}
        onChange={setSizes}
      />
      <Readout testID="SEL-05-sizes-value">{`sizes ${sizes.low} to ${sizes.high}`}</Readout>
    </Element>
  );
}

// MARK: - SEL-51

const sizeOptions = ['XS', 'S', 'M', 'L', 'XL'];

/** iOS: every Picker is a wheel, styled through itemStyle. */
function WheelPicker() {
  const colors = useColors();
  const [size, setSize] = useState('M');
  return (
    <>
      <Caption>A wheel, with itemStyle</Caption>
      <Picker
        testID="SEL-51-wheel"
        selectedValue={size}
        onValueChange={value => setSize(value)}
        style={styles.wheel}
        itemStyle={[styles.wheelItem, { color: colors.onSurface }]}
        selectionColor={colors.accentContainer}
      >
        {sizeOptions.map(option => (
          <Picker.Item key={option} label={option} value={option} />
        ))}
      </Picker>
      <Readout testID="SEL-51-wheel-value">{`selected: ${size}`}</Readout>
    </>
  );
}

/** Android: a dialog or a dropdown, with a prompt and a disabled item. */
function AndroidPickers() {
  const colors = useColors();
  const [dialog, setDialog] = useState('M');
  const [dropdown, setDropdown] = useState('S');
  const pickerStyle = [
    styles.androidPicker,
    {
      color: colors.onSurface,
      backgroundColor: colors.surfaceContainer,
    },
  ];
  const items = (disabledOption: string) =>
    sizeOptions.map(option => (
      <Picker.Item
        key={option}
        label={option === disabledOption ? `${option} (sold out)` : option}
        value={option}
        enabled={option !== disabledOption}
        color={option === disabledOption ? colors.outline : undefined}
      />
    ));
  return (
    <>
      <Caption>mode dialog, with a prompt</Caption>
      <Picker
        testID="SEL-51-dialog"
        mode="dialog"
        prompt="Choose a size"
        selectedValue={dialog}
        onValueChange={value => setDialog(value)}
        dropdownIconColor={colors.onSurface}
        style={pickerStyle}
      >
        {items('XL')}
      </Picker>
      <Readout testID="SEL-51-dialog-value">{`selected: ${dialog}`}</Readout>
      <Caption>
        mode dropdown, with dropdownIconColor and a disabled item
      </Caption>
      <Picker
        testID="SEL-51-dropdown"
        mode="dropdown"
        selectedValue={dropdown}
        onValueChange={value => setDropdown(value)}
        dropdownIconColor={colors.accent}
        dropdownIconRippleColor={colors.accentContainer}
        style={pickerStyle}
      >
        {items('XS')}
      </Picker>
      <Readout testID="SEL-51-dropdown-value">{`selected: ${dropdown}`}</Readout>
      <Caption>Disabled</Caption>
      <Picker
        testID="SEL-51-disabled"
        enabled={false}
        selectedValue="M"
        style={pickerStyle}
      >
        {items('')}
      </Picker>
    </>
  );
}

export function Pickers() {
  return (
    <Element
      id="SEL-51"
      title="Picker"
      note="The community Picker draws a wheel on iOS and a dialog or a dropdown on Android, so each platform shows its own."
    >
      {Platform.OS === 'ios' ? <WheelPicker /> : <AndroidPickers />}
    </Element>
  );
}

const styles = StyleSheet.create({
  wheel: {
    alignSelf: 'stretch',
  },
  wheelItem: {
    fontSize: 20,
  },
  androidPicker: {
    alignSelf: 'stretch',
  },
});

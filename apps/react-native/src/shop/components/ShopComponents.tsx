import React, { useState } from 'react';
import {
  ActivityIndicator,
  Pressable,
  StyleProp,
  StyleSheet,
  Text,
  TextInput,
  TextInputInstance,
  TextInputProps,
  View,
  ViewStyle,
} from 'react-native';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import Svg, { Path } from 'react-native-svg';
import { useColors } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { type } from '../../theme/type';
import { useShopFlow } from '../navigation';

export type IconName = React.ComponentProps<typeof Ionicons>['name'];

/** The shop's name, as it is written at the top of its screens. */
export function ShopWordmark() {
  const colors = useColors();
  return (
    <View
      style={styles.wordmark}
      accessible
      accessibilityLabel="Shop"
      accessibilityRole="header"
    >
      <Text
        style={[
          type.titleMedium,
          styles.wordmarkText,
          { color: colors.onSurface },
        ]}
      >
        SHOP
      </Text>
      <View style={[styles.wordmarkDot, { backgroundColor: colors.accent }]} />
    </View>
  );
}

/**
 * The frame every text field of the shop sits in: a small label, the field, and a line for an
 * error (catalog row INP-05). `children` is the field, or a text that stands in for one.
 */
export function ShopFieldFrame({
  label,
  error,
  focused = false,
  trailing,
  children,
}: {
  label: string;
  error?: string;
  focused?: boolean;
  trailing?: React.ReactNode;
  children: React.ReactNode;
}) {
  const colors = useColors();
  const border = error
    ? colors.error
    : focused
    ? colors.primary
    : colors.outline;
  return (
    <View style={styles.fieldBlock}>
      <View
        style={[
          styles.field,
          {
            backgroundColor: colors.background,
            borderColor: border,
          },
          focused || error ? styles.thick : styles.thin,
        ]}
      >
        <View style={styles.fieldBody}>
          <Text
            style={[
              type.labelSmall,
              { color: error ? colors.error : colors.onSurfaceVariant },
            ]}
          >
            {label}
          </Text>
          {children}
        </View>
        {trailing}
      </View>
      {error ? (
        <Text
          style={[type.bodySmall, styles.fieldError, { color: colors.error }]}
        >
          {error}
        </Text>
      ) : null}
    </View>
  );
}

type ShopFieldProps = TextInputProps & {
  label: string;
  error?: string;
  trailing?: React.ReactNode;
  ref?: React.Ref<TextInputInstance>;
};

/** A text field in the shop's frame. It draws its own border while it has the focus. */
export function ShopField({
  label,
  error,
  trailing,
  ref,
  style,
  onFocus,
  onBlur,
  ...input
}: ShopFieldProps) {
  const colors = useColors();
  const [focused, setFocused] = useState(false);
  return (
    <ShopFieldFrame
      label={label}
      error={error}
      focused={focused}
      trailing={trailing}
    >
      <TextInput
        ref={ref}
        placeholderTextColor={colors.onSurfaceVariant}
        {...input}
        accessibilityLabel={input.accessibilityLabel ?? label}
        onFocus={event => {
          setFocused(true);
          onFocus?.(event);
        }}
        onBlur={event => {
          setFocused(false);
          onBlur?.(event);
        }}
        style={[
          type.bodyLarge,
          styles.input,
          { color: colors.onSurface },
          style,
        ]}
      />
    </ShopFieldFrame>
  );
}

/** The eye button beside a password field (catalog row INP-08). */
export function PasswordEyeButton({
  visible,
  onPress,
  testID,
}: {
  visible: boolean;
  onPress: () => void;
  testID: string;
}) {
  const colors = useColors();
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      accessibilityLabel={visible ? 'Hide password' : 'Show password'}
      onPress={onPress}
      style={styles.iconButton}
    >
      <Ionicons
        name={visible ? 'eye-off-outline' : 'eye-outline'}
        size={22}
        color={colors.onSurfaceVariant}
      />
    </Pressable>
  );
}

type ButtonProps = {
  title: string;
  onPress: () => void;
  testID?: string;
  disabled?: boolean;
  loading?: boolean;
  icon?: IconName;
  style?: StyleProp<ViewStyle>;
};

/** The shop's main button: filled with ink, as wide as its container. */
export function PrimaryButton({
  title,
  onPress,
  testID,
  disabled = false,
  loading = false,
  icon,
  style,
}: ButtonProps) {
  const colors = useColors();
  const off = disabled || loading;
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      accessibilityLabel={title}
      accessibilityState={{ disabled: off, busy: loading }}
      disabled={off}
      onPress={onPress}
      style={({ pressed }) => [
        styles.primary,
        { backgroundColor: colors.primary },
        disabled && styles.disabled,
        pressed && styles.primaryPressed,
        style,
      ]}
    >
      {loading ? (
        <ActivityIndicator color={colors.onPrimary} />
      ) : (
        <View style={styles.buttonContent}>
          {icon ? (
            <Ionicons name={icon} size={18} color={colors.onPrimary} />
          ) : null}
          <Text style={[type.labelLarge, { color: colors.onPrimary }]}>
            {title}
          </Text>
        </View>
      )}
    </Pressable>
  );
}

/** The shop's second button: an outline, as wide as its container. */
export function OutlinedButton({
  title,
  onPress,
  testID,
  disabled = false,
  style,
}: ButtonProps) {
  const colors = useColors();
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      accessibilityState={{ disabled }}
      disabled={disabled}
      onPress={onPress}
      style={({ pressed }) => [
        styles.primary,
        styles.outlined,
        {
          borderColor: colors.outline,
          backgroundColor: pressed
            ? colors.surfaceContainerHigh
            : colors.background,
        },
        disabled && styles.disabled,
        style,
      ]}
    >
      <Text style={[type.labelLarge, { color: colors.primary }]}>{title}</Text>
    </Pressable>
  );
}

/** A button that is only its text, for links such as "Forgot password?". */
export function TextButton({
  title,
  onPress,
  testID,
  disabled = false,
  icon,
  color,
  accessibilityLabel,
}: ButtonProps & { color?: string; accessibilityLabel?: string }) {
  const colors = useColors();
  const tint = color ?? colors.primary;
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      accessibilityLabel={accessibilityLabel ?? title}
      accessibilityState={{ disabled }}
      disabled={disabled}
      onPress={onPress}
      hitSlop={4}
      style={({ pressed }) => [
        styles.textButton,
        (pressed || disabled) && styles.textButtonPressed,
      ]}
    >
      {icon ? <Ionicons name={icon} size={16} color={tint} /> : null}
      <Text style={[type.labelLarge, { color: tint }]}>{title}</Text>
    </Pressable>
  );
}

/** A small tonal button, such as "Use the test card" or "Clear filters". */
export function TonalButton({ title, onPress, testID }: ButtonProps) {
  const colors = useColors();
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      onPress={onPress}
      style={({ pressed }) => [
        styles.tonal,
        { backgroundColor: colors.secondaryContainer },
        pressed && styles.textButtonPressed,
      ]}
    >
      <Text style={[type.labelLarge, { color: colors.onSecondaryContainer }]}>
        {title}
      </Text>
    </Pressable>
  );
}

/**
 * A checkbox of the shop's own (catalog row SEL-01): on, off, or mixed when it stands for
 * several boxes that do not agree. The tick is drawn with react-native-svg.
 */
export function Checkbox({
  checked,
  onPress,
  label,
  testID,
  disabled = false,
}: {
  checked: boolean | 'mixed';
  onPress: () => void;
  label: React.ReactNode;
  testID: string;
  disabled?: boolean;
}) {
  const colors = useColors();
  const filled = checked !== false;
  return (
    <Pressable
      testID={testID}
      accessibilityRole="checkbox"
      accessibilityState={{ checked, disabled }}
      disabled={disabled}
      onPress={onPress}
      style={[styles.checkboxRow, disabled && styles.disabledSoft]}
    >
      <View
        style={[
          styles.checkbox,
          {
            borderColor: filled ? colors.primary : colors.outline,
          },
          filled && { backgroundColor: colors.primary },
        ]}
      >
        {filled ? (
          <Svg width={14} height={14} viewBox="0 0 14 14">
            <Path
              d={
                checked === 'mixed'
                  ? 'M3 7 L11 7'
                  : 'M2.5 7.5 L5.5 10.5 L11.5 3.5'
              }
              stroke={colors.onPrimary}
              strokeWidth={2.2}
              strokeLinecap="round"
              strokeLinejoin="round"
              fill="none"
            />
          </Svg>
        ) : null}
      </View>
      <View style={styles.checkboxLabel}>{label}</View>
    </Pressable>
  );
}

/** A line with a word in the middle, such as "or". */
export function LabeledDivider({ text }: { text: string }) {
  const colors = useColors();
  return (
    <View style={styles.labeledDivider}>
      <View
        style={[styles.dividerLine, { backgroundColor: colors.outlineVariant }]}
      />
      <Text style={[type.labelMedium, { color: colors.onSurfaceVariant }]}>
        {text}
      </Text>
      <View
        style={[styles.dividerLine, { backgroundColor: colors.outlineVariant }]}
      />
    </View>
  );
}

/** A thin rule between parts of a page. */
export function Divider({ style }: { style?: StyleProp<ViewStyle> }) {
  const colors = useColors();
  return (
    <View
      style={[styles.rule, { backgroundColor: colors.outlineVariant }, style]}
    />
  );
}

/** An icon button for a header, with an optional number on it. */
export function HeaderIconButton({
  icon,
  label,
  onPress,
  testID,
  badge = 0,
  color,
}: {
  icon: IconName;
  label: string;
  onPress: () => void;
  testID: string;
  badge?: number;
  color?: string;
}) {
  const colors = useColors();
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      accessibilityLabel={badge > 0 ? `${label}, ${badge}` : label}
      onPress={onPress}
      hitSlop={8}
      style={styles.headerButton}
    >
      <Ionicons name={icon} size={22} color={color ?? colors.onSurface} />
      {badge > 0 ? <Badge count={badge} /> : null}
    </Pressable>
  );
}

/** A number in a small pill over an icon (catalog row SRF-07). */
export function Badge({ count }: { count: number }) {
  const colors = useColors();
  return (
    <View style={[styles.badge, { backgroundColor: colors.accent }]}>
      <Text style={[styles.badgeText, { color: colors.onAccent }]}>
        {count}
      </Text>
    </View>
  );
}

/** The button that opens the settings and SDK panel, at the end of every shop header. */
export function SettingsHeaderButton() {
  const flow = useShopFlow();
  return (
    <HeaderIconButton
      icon="options-outline"
      label="Settings and SDK panel"
      testID="SETTINGS-open"
      onPress={flow.openSettings}
    />
  );
}

/** The back chevron of the shop's first screens: it leaves the shop for the app's home screen. */
export function LeaveShopButton({
  testID,
  label,
}: {
  testID: string;
  label: string;
}) {
  const flow = useShopFlow();
  return (
    <HeaderIconButton
      icon="chevron-back"
      label={label}
      testID={testID}
      onPress={flow.leaveShop}
    />
  );
}

/** Several header buttons side by side. */
export function HeaderButtons({ children }: { children: React.ReactNode }) {
  return <View style={styles.headerButtons}>{children}</View>;
}

/** What a list or a page shows when it has nothing: an icon, a title, a line and a button. */
export function EmptyState({
  icon,
  title,
  text,
  action,
  testID,
}: {
  icon?: IconName;
  title: string;
  text: string;
  action?: React.ReactNode;
  testID?: string;
}) {
  const colors = useColors();
  return (
    <View testID={testID} style={styles.empty}>
      {icon ? (
        <Ionicons name={icon} size={44} color={colors.onSurfaceVariant} />
      ) : null}
      <Text
        style={[
          type.headlineSmall,
          styles.emptyTitle,
          { color: colors.onSurface },
        ]}
      >
        {title}
      </Text>
      <Text
        style={[
          type.bodyLarge,
          styles.emptyText,
          { color: colors.onSurfaceVariant },
        ]}
      >
        {text}
      </Text>
      {action ? <View style={styles.emptyAction}>{action}</View> : null}
    </View>
  );
}

const styles = StyleSheet.create({
  wordmark: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 2,
  },
  wordmarkText: {
    letterSpacing: 6,
  },
  wordmarkDot: {
    width: 8,
    height: 8,
    borderRadius: 4,
  },
  fieldBlock: {
    gap: 4,
  },
  field: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    minHeight: 60,
    paddingHorizontal: 16,
    paddingVertical: 8,
    borderRadius: radius.medium,
    borderCurve: 'continuous',
  },
  fieldBody: {
    flex: 1,
    gap: 2,
  },
  fieldError: {
    paddingHorizontal: 16,
  },
  input: {
    padding: 0,
    margin: 0,
    minHeight: 24,
  },
  iconButton: {
    width: 44,
    height: 44,
    alignItems: 'center',
    justifyContent: 'center',
  },
  primary: {
    minHeight: 56,
    borderRadius: radius.medium,
    borderCurve: 'continuous',
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: 20,
  },
  primaryPressed: {
    opacity: 0.85,
    transform: [{ scale: 0.985 }],
  },
  outlined: {
    borderWidth: 1,
  },
  disabled: {
    opacity: 0.4,
  },
  disabledSoft: {
    opacity: 0.6,
  },
  buttonContent: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  textButton: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    paddingVertical: 12,
    paddingHorizontal: 4,
  },
  textButtonPressed: {
    opacity: 0.5,
  },
  tonal: {
    alignSelf: 'flex-end',
    paddingHorizontal: 16,
    paddingVertical: 10,
    borderRadius: radius.small,
  },
  checkboxRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    paddingVertical: 12,
  },
  checkbox: {
    width: 22,
    height: 22,
    borderRadius: 5,
    borderWidth: 2,
    alignItems: 'center',
    justifyContent: 'center',
  },
  checkboxLabel: {
    flexShrink: 1,
  },
  labeledDivider: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 16,
  },
  dividerLine: {
    flex: 1,
    height: StyleSheet.hairlineWidth * 2,
  },
  rule: {
    height: StyleSheet.hairlineWidth * 2,
  },
  headerButton: {
    width: 36,
    height: 36,
    alignItems: 'center',
    justifyContent: 'center',
  },
  headerButtons: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 4,
  },
  badge: {
    position: 'absolute',
    top: 0,
    right: -2,
    minWidth: 16,
    height: 16,
    borderRadius: 8,
    paddingHorizontal: 4,
    alignItems: 'center',
    justifyContent: 'center',
  },
  badgeText: {
    fontSize: 10,
    fontWeight: '700',
  },
  empty: {
    alignItems: 'center',
    paddingHorizontal: 32,
    paddingVertical: 48,
  },
  emptyTitle: {
    marginTop: 12,
    textAlign: 'center',
  },
  emptyText: {
    marginTop: 6,
    textAlign: 'center',
  },
  emptyAction: {
    marginTop: 20,
  },
  thick: {
    borderWidth: 2,
  },
  thin: {
    borderWidth: 1,
  },
});

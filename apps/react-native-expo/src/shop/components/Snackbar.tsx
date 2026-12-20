import React, { useCallback, useEffect, useRef, useState } from 'react';
import { Pressable, StyleSheet, Text } from 'react-native';
import Animated, { FadeOut, SlideInDown } from 'react-native-reanimated';
import { useColors } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { type } from '../../theme/type';

/** A short message at the bottom of the screen, with at most one action such as Undo. */
export type ShopNotice = {
  id: number;
  message: string;
  actionTitle?: string;
  action?: () => void;
  /** How long the message stays. */
  seconds: number;
};

let nextNoticeId = 1;

/** The notice on screen, and a way to show a new one, which takes the old one's place. */
export function useSnackbar() {
  const [notice, setNotice] = useState<ShopNotice | undefined>();
  const show = useCallback((change: Omit<ShopNotice, 'id'>) => {
    setNotice({ ...change, id: nextNoticeId++ });
  }, []);
  const clear = useCallback(() => setNotice(undefined), []);
  return { notice, show, clear };
}

/**
 * The snackbar itself: a message of the shop's own, in an animated view (catalog row OVL-13).
 * It clears the notice when its time is up or its action is tapped.
 */
export function ShopSnackbar({
  notice,
  onClear,
}: {
  notice: ShopNotice | undefined;
  onClear: () => void;
}) {
  const colors = useColors();
  const clearRef = useRef(onClear);
  clearRef.current = onClear;

  useEffect(() => {
    if (!notice) {
      return;
    }
    const timer = setTimeout(() => clearRef.current(), notice.seconds * 1000);
    return () => clearTimeout(timer);
  }, [notice]);

  if (!notice) {
    return null;
  }
  return (
    <Animated.View
      key={notice.id}
      testID="SHOP-snackbar"
      entering={SlideInDown.springify().damping(18)}
      exiting={FadeOut.duration(150)}
      accessibilityLiveRegion="polite"
      style={[styles.bar, { backgroundColor: colors.inverseSurface }]}
    >
      <Text
        style={[
          type.bodyMedium,
          styles.message,
          { color: colors.inverseOnSurface },
        ]}
      >
        {notice.message}
      </Text>
      {notice.actionTitle ? (
        <Pressable
          testID="SHOP-snackbar-action"
          accessibilityRole="button"
          hitSlop={8}
          onPress={() => {
            notice.action?.();
            onClear();
          }}
        >
          <Text style={[type.labelLarge, { color: colors.accentOnInverse }]}>
            {notice.actionTitle}
          </Text>
        </Pressable>
      ) : null}
    </Animated.View>
  );
}

const styles = StyleSheet.create({
  bar: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    marginHorizontal: 16,
    marginBottom: 12,
    paddingHorizontal: 16,
    paddingVertical: 14,
    borderRadius: radius.small,
    boxShadow: '0 4px 8px rgba(0, 0, 0, 0.2)',
  },
  message: {
    flex: 1,
  },
});

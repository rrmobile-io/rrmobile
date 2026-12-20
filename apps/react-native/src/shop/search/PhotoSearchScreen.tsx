import React, { useEffect, useRef, useState } from 'react';
import {
  ActivityIndicator,
  Linking,
  Pressable,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { useIsFocused } from '@react-navigation/native';
import Animated, { FadeIn, FadeOut } from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  Camera,
  useCameraDevice,
  useCameraPermission,
} from 'react-native-vision-camera';
import { useColors } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { type } from '../../theme/type';
import { useShopStore } from '../data/shopState';
import { TabScreenProps } from '../navigation';

/**
 * SHP-06, search by photo: the camera, and a button that "finds" similar items.
 *
 * A demo: no picture is taken, and the result is always the same search. For a recorder the
 * camera preview is content with no structure, which must become a placeholder (catalog row
 * PLC-06), and the screen asks for a permission in a system dialog, only from its own button.
 */
export function PhotoSearchScreen({
  navigation,
}: TabScreenProps<'PhotoSearch'>) {
  const colors = useColors();
  const store = useShopStore();
  const insets = useSafeAreaInsets();
  const focused = useIsFocused();
  const permission = useCameraPermission();
  const back = useCameraDevice('back');
  const front = useCameraDevice('front');
  const device = back ?? front;
  const [searching, setSearching] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);

  useEffect(() => () => clearTimeout(timer.current), []);

  // The fake search: a short wait, then always the same result.
  const search = () => {
    setSearching(true);
    timer.current = setTimeout(() => {
      store.setPhotoSearchQuery('dress');
      navigation.goBack();
    }, 1500);
  };

  const denied = !permission.hasPermission && !permission.canRequestPermission;

  let content: React.ReactNode;
  if (!permission.hasPermission) {
    content = (
      <View testID="SHP-06-camera-permission" style={styles.message}>
        <Ionicons name="camera-outline" size={52} color="#FFFFFF" />
        <Text style={[type.headlineSmall, styles.white]}>
          {denied ? 'Camera access is off' : 'Search with your camera'}
        </Text>
        <Text style={[type.bodyLarge, styles.dim]}>
          {denied
            ? 'Turn on camera access for this app in Settings to search by photo.'
            : 'Point your camera at something you like and the shop finds similar items. No picture is taken or saved.'}
        </Text>
        {denied ? (
          // The system asks once only; after a no, the way back is the Settings app.
          <CameraButton
            testID="SHP-06-camera-settings"
            title="Open Settings"
            onPress={() => Linking.openSettings()}
          />
        ) : (
          <CameraButton
            testID="SHP-06-camera-allow"
            title="Allow camera"
            onPress={() => permission.requestPermission()}
          />
        )}
      </View>
    );
  } else {
    content = (
      <View style={styles.fill}>
        {device ? (
          <>
            {/* The camera view takes no testID, so a view around it carries one. */}
            <View testID="SHP-06-viewfinder" style={StyleSheet.absoluteFill}>
              <Camera
                style={StyleSheet.absoluteFill}
                device={device}
                isActive={focused}
              />
            </View>
            <View
              style={styles.frame}
              importantForAccessibility="no-hide-descendants"
            />
            <Text
              style={[
                type.titleMedium,
                styles.hint,
                styles.white,
                { top: insets.top + 72 },
              ]}
            >
              Point at a dress, a bag or a pair of glasses
            </Text>
          </>
        ) : (
          <View testID="SHP-06-no-camera" style={styles.message}>
            <Text style={[type.headlineSmall, styles.white]}>No camera</Text>
            <Text style={[type.bodyLarge, styles.dim]}>
              This device has no camera the app can use. The demo search still
              works: tap the button below.
            </Text>
          </View>
        )}
        <Pressable
          testID="SHP-06-shutter"
          accessibilityRole="button"
          accessibilityLabel="Find similar items"
          disabled={searching}
          onPress={search}
          style={({ pressed }) => [
            styles.shutter,
            { bottom: insets.bottom + 40 },
            pressed && styles.pressed,
          ]}
        >
          <View style={styles.shutterInner}>
            <Ionicons name="search" size={28} color="#000000" />
          </View>
        </Pressable>
      </View>
    );
  }

  return (
    <View testID="SHP-06-photo-screen" style={styles.page}>
      {content}
      {searching ? (
        <Animated.View
          entering={FadeIn.duration(200)}
          exiting={FadeOut.duration(200)}
          style={styles.scrim}
        >
          <View
            style={[
              styles.searchingCard,
              { backgroundColor: colors.surfaceContainerHigh },
            ]}
          >
            <ActivityIndicator size="large" color={colors.onSurface} />
            <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
              Looking for similar items…
            </Text>
          </View>
        </Animated.View>
      ) : null}
      <Pressable
        testID="SHP-06-photo-close"
        accessibilityRole="button"
        accessibilityLabel="Close the camera"
        onPress={() => navigation.goBack()}
        style={[styles.close, { top: insets.top }]}
      >
        <Ionicons name="close" size={24} color="#FFFFFF" />
      </Pressable>
    </View>
  );
}

function CameraButton({
  title,
  onPress,
  testID,
}: {
  title: string;
  onPress: () => void;
  testID: string;
}) {
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      onPress={onPress}
      style={({ pressed }) => [styles.cameraButton, pressed && styles.pressed]}
    >
      <Text style={[type.labelLarge, styles.black]}>{title}</Text>
    </Pressable>
  );
}

// The camera screen is black in both themes, as a camera is.
const styles = StyleSheet.create({
  page: {
    flex: 1,
    backgroundColor: '#000000',
  },
  fill: {
    flex: 1,
  },
  message: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    gap: 16,
    padding: 32,
  },
  white: {
    color: '#FFFFFF',
    textAlign: 'center',
  },
  dim: {
    color: 'rgba(255, 255, 255, 0.8)',
    textAlign: 'center',
  },
  black: {
    color: '#000000',
  },
  frame: {
    position: 'absolute',
    alignSelf: 'center',
    top: '50%',
    width: 260,
    height: 260,
    marginTop: -130,
    borderRadius: 28,
    borderCurve: 'continuous',
    borderWidth: 3,
    borderColor: 'rgba(255, 255, 255, 0.85)',
  },
  hint: {
    position: 'absolute',
    start: 32,
    end: 32,
  },
  shutter: {
    position: 'absolute',
    alignSelf: 'center',
    width: 84,
    height: 84,
    borderRadius: 42,
    borderWidth: 4,
    borderColor: 'rgba(255, 255, 255, 0.5)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  shutterInner: {
    width: 72,
    height: 72,
    borderRadius: 36,
    backgroundColor: '#FFFFFF',
    alignItems: 'center',
    justifyContent: 'center',
  },
  pressed: {
    opacity: 0.8,
    transform: [{ scale: 0.98 }],
  },
  cameraButton: {
    alignSelf: 'stretch',
    minHeight: 56,
    marginTop: 8,
    borderRadius: radius.medium,
    backgroundColor: '#FFFFFF',
    alignItems: 'center',
    justifyContent: 'center',
  },
  scrim: {
    ...StyleSheet.absoluteFill,
    backgroundColor: 'rgba(0, 0, 0, 0.6)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  searchingCard: {
    alignItems: 'center',
    gap: 16,
    padding: 24,
    borderRadius: radius.large,
  },
  close: {
    position: 'absolute',
    start: 8,
    width: 48,
    height: 48,
    alignItems: 'center',
    justifyContent: 'center',
  },
});

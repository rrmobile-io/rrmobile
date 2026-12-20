import React, { useCallback, useEffect, useRef, useState } from 'react';
import {
  ActivityIndicator,
  Linking,
  Platform,
  Pressable,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { useIsFocused, useNavigation } from 'expo-router';
import Animated, { FadeIn, FadeOut } from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { type CameraType, CameraView, useCameraPermissions } from 'expo-camera';
import { useColors } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { type } from '../../theme/type';
import { useShopStore } from '../data/shopState';

/**
 * SHP-06, search by photo: the camera, and a button that "finds" similar items.
 *
 * A demo: no picture is taken, and the result is always the same search. For a recorder the
 * camera preview is content with no structure, which must become a placeholder (catalog row
 * PLC-06), and the screen asks for a permission in a system dialog, only from its own button.
 * The camera is expo-camera's CameraView.
 */
export function PhotoSearchScreen() {
  const navigation = useNavigation();
  const colors = useColors();
  const store = useShopStore();
  const insets = useSafeAreaInsets();
  const focused = useIsFocused();
  const [permission, requestPermission] = useCameraPermissions();
  const [noCamera, setNoCamera] = useState(false);
  const markNoCamera = useCallback(() => setNoCamera(true), []);
  const camera = useCameraFinder(markNoCamera);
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

  // The system asks once only on iOS, and twice on Android; after that the answer is final.
  const denied =
    permission !== null && !permission.granted && !permission.canAskAgain;

  let content: React.ReactNode;
  if (permission === null) {
    // The answer is still being read: the screen stays black for that moment.
    content = null;
  } else if (!permission.granted) {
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
            onPress={() => requestPermission()}
          />
        )}
      </View>
    );
  } else {
    content = (
      <View style={styles.fill}>
        {!noCamera ? (
          <>
            {/* A view around the camera carries the testID, as in the bare app. */}
            <View testID="SHP-06-viewfinder" style={StyleSheet.absoluteFill}>
              {/* expo-camera stops the camera only on iOS with `active`, so the camera is
                  taken away while another screen is on top. */}
              {focused ? (
                <CameraView
                  ref={camera.ref}
                  style={StyleSheet.absoluteFill}
                  facing={camera.facing}
                  onCameraReady={camera.onCameraReady}
                  onMountError={camera.onMountError}
                />
              ) : null}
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

/**
 * expo-camera has no list of cameras, so the preview starts on the back camera and moves to the
 * front one when there is no back camera; with neither, it calls `onNone`. On Android a missing
 * camera is a mount error. On iOS the preview starts without one and reports it ready, so the
 * lenses of the side in use are checked once it is.
 */
function useCameraFinder(onNone: () => void) {
  const ref = useRef<CameraView>(null);
  const [facing, setFacing] = useState<CameraType>('back');
  const [started, setStarted] = useState(false);

  const missing = useCallback(() => {
    if (facing === 'back') {
      setFacing('front');
    } else {
      onNone();
    }
  }, [facing, onNone]);

  useEffect(() => {
    if (!started || Platform.OS !== 'ios') {
      return;
    }
    let live = true;
    ref.current?.getAvailableLensesAsync().then(lenses => {
      if (live && lenses.length === 0) {
        missing();
      }
    });
    return () => {
      live = false;
    };
  }, [started, missing]);

  return {
    ref,
    facing,
    onCameraReady: () => setStarted(true),
    onMountError: missing,
  };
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

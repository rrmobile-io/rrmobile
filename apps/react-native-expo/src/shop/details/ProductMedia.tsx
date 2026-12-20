import React, { useCallback, useState } from 'react';
import {
  Image,
  StyleSheet,
  Text,
  useWindowDimensions,
  View,
} from 'react-native';
import { useFocusEffect } from 'expo-router';
import {
  GestureDetector,
  usePanGesture,
  usePinchGesture,
  useRotationGesture,
  useSimultaneousGestures,
  useTapGesture,
} from 'react-native-gesture-handler';
import PagerView from 'react-native-pager-view';
import Animated, {
  useAnimatedStyle,
  useSharedValue,
  withSpring,
} from 'react-native-reanimated';
import { useVideoPlayer, VideoView } from 'expo-video';
import { useColors } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { type } from '../../theme/type';
import { Product, productPhotos } from '../data/shopData';

/**
 * The photos of a product, one page each in a PagerView, with dots below (catalog row SCR-08).
 * Each photo can be pinched, turned and dragged; a double tap puts it back (GES-06). The first
 * photo carries the tag of the photo the user tapped, so it grows from there (ANI-07).
 */
export function ProductPhotoPager({
  product,
  sharedTag,
}: {
  product: Product;
  sharedTag?: string;
}) {
  const colors = useColors();
  const { height } = useWindowDimensions();
  const [page, setPage] = useState(0);
  const photos = productPhotos(product);
  return (
    <View style={styles.pagerBlock}>
      <PagerView
        testID="SHP-07-photos"
        style={{ height: height * 0.55 }}
        initialPage={0}
        onPageSelected={event => setPage(event.nativeEvent.position)}
      >
        {photos.map((uri, index) => (
          <View key={uri} collapsable={false} style={styles.page}>
            <ZoomablePhoto
              uri={uri}
              testID={`SHP-07-photo-${index}`}
              label={`${product.name}, photo ${index + 1} of ${photos.length}`}
              sharedTag={index === 0 ? sharedTag : undefined}
            />
          </View>
        ))}
      </PagerView>
      <View
        testID="SHP-07-photo-dots"
        accessible
        accessibilityLabel={`Photo ${page + 1} of ${photos.length}`}
        style={styles.dots}
      >
        {photos.map((uri, index) => (
          <View
            key={uri}
            style={[
              styles.dot,
              index === page ? styles.dotActive : undefined,
              {
                backgroundColor:
                  index === page ? colors.primary : colors.outlineVariant,
              },
            ]}
          />
        ))}
      </View>
    </View>
  );
}

/**
 * One photo that can be zoomed from 1 to 4 times, turned with two fingers, and dragged while
 * it is zoomed. While it is not zoomed, a drag goes to the pager. The gestures come from
 * react-native-gesture-handler and move the photo on the UI thread with Reanimated.
 */
function ZoomablePhoto({
  uri,
  testID,
  label,
  sharedTag,
}: {
  uri: string;
  testID: string;
  label: string;
  sharedTag?: string;
}) {
  const colors = useColors();
  const scale = useSharedValue(1);
  const savedScale = useSharedValue(1);
  const angle = useSharedValue(0);
  const savedAngle = useSharedValue(0);
  const x = useSharedValue(0);
  const y = useSharedValue(0);
  const savedX = useSharedValue(0);
  const savedY = useSharedValue(0);
  const zoomed = useSharedValue(false);

  const pinch = usePinchGesture({
    onUpdate: event => {
      'worklet';
      scale.value = Math.min(Math.max(savedScale.value * event.scale, 1), 4);
      zoomed.value = scale.value > 1;
    },
    onDeactivate: () => {
      'worklet';
      savedScale.value = scale.value;
      if (scale.value === 1) {
        x.value = withSpring(0);
        y.value = withSpring(0);
        savedX.value = 0;
        savedY.value = 0;
      }
    },
  });
  const rotation = useRotationGesture({
    onUpdate: event => {
      'worklet';
      angle.value = savedAngle.value + event.rotation;
    },
    onDeactivate: () => {
      'worklet';
      savedAngle.value = angle.value;
    },
  });
  const pan = usePanGesture({
    enabled: zoomed,
    onUpdate: event => {
      'worklet';
      x.value = savedX.value + event.translationX;
      y.value = savedY.value + event.translationY;
    },
    onDeactivate: () => {
      'worklet';
      savedX.value = x.value;
      savedY.value = y.value;
    },
  });
  const doubleTap = useTapGesture({
    numberOfTaps: 2,
    onActivate: () => {
      'worklet';
      scale.value = withSpring(1);
      angle.value = withSpring(0);
      x.value = withSpring(0);
      y.value = withSpring(0);
      savedScale.value = 1;
      savedAngle.value = 0;
      savedX.value = 0;
      savedY.value = 0;
      zoomed.value = false;
    },
  });
  const gesture = useSimultaneousGestures(pinch, rotation, pan, doubleTap);

  const photoStyle = useAnimatedStyle(() => ({
    transform: [
      { translateX: x.value },
      { translateY: y.value },
      { scale: scale.value },
      { rotate: `${angle.value}rad` },
    ],
  }));

  return (
    <GestureDetector gesture={gesture}>
      <View
        testID={testID}
        accessible
        accessibilityRole="image"
        accessibilityLabel={label}
        collapsable={false}
        style={[
          styles.zoomBox,
          { backgroundColor: colors.surfaceContainerHigh },
        ]}
      >
        <Animated.View style={[styles.zoomed, photoStyle]}>
          {sharedTag ? (
            <Animated.Image
              source={{ uri }}
              resizeMode="contain"
              style={styles.photo}
              sharedTransitionTag={sharedTag}
            />
          ) : (
            <Image source={{ uri }} resizeMode="contain" style={styles.photo} />
          )}
        </Animated.View>
      </View>
    </GestureDetector>
  );
}

/**
 * A short silent clip that loops, in expo-video with the native controls (catalog row PLC-05).
 * It is paused until the user plays it, and pauses when the screen is left. A recorder gets no
 * structure from a video: it must show a placeholder.
 */
export function ProductVideo() {
  const player = useVideoPlayer(
    require('../assets/product_clip.mp4'),
    created => {
      created.muted = true;
      created.loop = true;
    },
  );
  useFocusEffect(
    useCallback(() => {
      return () => {
        // The player may already be released when the screen is closed.
        try {
          player.pause();
        } catch {}
      };
    }, [player]),
  );
  return (
    <View testID="SHP-07-video" style={styles.video}>
      <VideoView
        player={player}
        style={StyleSheet.absoluteFill}
        nativeControls
        contentFit="contain"
      />
      <View style={styles.videoLabel} pointerEvents="none">
        <Text style={[type.labelMedium, styles.videoLabelText]}>Demo clip</Text>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  pagerBlock: {
    gap: 12,
  },
  page: {
    flex: 1,
  },
  zoomBox: {
    flex: 1,
    overflow: 'hidden',
  },
  zoomed: {
    flex: 1,
    padding: 24,
  },
  photo: {
    flex: 1,
    width: '100%',
  },
  dots: {
    flexDirection: 'row',
    justifyContent: 'center',
    gap: 6,
  },
  dot: {
    width: 8,
    height: 8,
    borderRadius: 4,
  },
  video: {
    aspectRatio: 16 / 9,
    backgroundColor: '#000000',
    borderRadius: radius.medium,
    borderCurve: 'continuous',
    overflow: 'hidden',
  },
  videoLabel: {
    position: 'absolute',
    top: 12,
    start: 12,
    paddingHorizontal: 8,
    paddingVertical: 2,
    borderRadius: radius.extraSmall,
    backgroundColor: 'rgba(0, 0, 0, 0.5)',
  },
  videoLabelText: {
    color: '#FFFFFF',
  },
  dotActive: {
    width: 22,
  },
});

import React, { useCallback, useEffect, useRef, useState } from 'react';
import {
  ImageRequireSource,
  Platform,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import LottieView from 'lottie-react-native';
import { useEventListener } from 'expo';
import { type CameraType, CameraView, useCameraPermissions } from 'expo-camera';
import { useVideoPlayer, VideoView } from 'expo-video';
import { BarChart, LineChart, PieChart } from 'react-native-gifted-charts';
import { Caption, Element, Readout } from '../../components/Element';
import {
  androidMapsKeyIsSet,
  AppleMapView,
  GoogleMapView,
  zoomForSpan,
} from '../../../config/maps';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { DemoButton, Notice, RunSwitch } from '../gfx/parts';
import confirmed from './assets/order_confirmed.json';
import { stores, storesRegion } from './stores';

// Rows PLC-04 to PLC-08: views whose content has no structure the recorder can read: a map,
// a video, the camera, a Lottie animation and charts.

// Metro hands a bundled file to the app as a number, the same kind of source as an image's.
const clip: ImageRequireSource = require('./assets/product_clip.mp4');

// MARK: - PLC-04

export function MapRow() {
  const colors = useColors();
  const showMap = Platform.OS === 'ios' || androidMapsKeyIsSet;
  const region = storesRegion();
  const camera = {
    coordinates: { latitude: region.latitude, longitude: region.longitude },
    zoom: zoomForSpan(region.longitudeDelta),
  };
  const route = [
    {
      id: 'route',
      coordinates: stores.map(store => ({
        latitude: store.latitude,
        longitude: store.longitude,
      })),
      color: colors.accent,
      width: 3,
    },
  ];
  const [first, ...others] = stores;
  return (
    <Element
      id="PLC-04"
      title="Map"
      note={
        Platform.OS === 'ios'
          ? "The shop's six stores on Apple's map, with a line between them. expo-maps draws it with SwiftUI's Map, which has no callouts: the first store has a label of the map's own instead. The map draws its own tiles, pins and labels, and takes its own gestures."
          : "The shop's six stores on Google's map, with a line between them. expo-maps draws it with Google's map for Jetpack Compose; a tap on a pin opens Google's info window, drawn by the map. The map draws its own tiles and pins, and takes its own gestures."
      }
    >
      {showMap ? (
        <View
          style={[styles.map, { borderColor: colors.outlineVariant }]}
          collapsable={false}
        >
          {Platform.OS === 'ios' ? (
            <AppleMapView
              testID="PLC-04-map"
              style={StyleSheet.absoluteFill}
              cameraPosition={camera}
              markers={others.map(store => ({
                id: store.id,
                coordinates: {
                  latitude: store.latitude,
                  longitude: store.longitude,
                },
                title: store.name,
                tintColor: colors.accent,
              }))}
              // In place of the bare app's callout: a label that SwiftUI's Map draws at the
              // store, with its tip on the spot.
              annotations={[
                {
                  id: first.id,
                  coordinates: {
                    latitude: first.latitude,
                    longitude: first.longitude,
                  },
                  text: `${first.name}\n${first.street}\nOpen ${first.hours}`,
                  backgroundColor: colors.surfaceContainerHigh,
                  textColor: colors.onSurface,
                  anchor: { x: 0.5, y: 1 },
                },
              ]}
              polylines={route}
            />
          ) : (
            // Google's markers in expo-maps take no color, so every pin is Google's red.
            <GoogleMapView
              testID="PLC-04-map"
              style={StyleSheet.absoluteFill}
              cameraPosition={camera}
              markers={stores.map((store, index) => ({
                id: store.id,
                coordinates: {
                  latitude: store.latitude,
                  longitude: store.longitude,
                },
                title: store.name,
                snippet:
                  index === 0
                    ? `${store.street}, open ${store.hours}`
                    : store.street,
              }))}
              polylines={route}
            />
          )}
        </View>
      ) : (
        <Notice
          testID="PLC-04-no-key"
          title="No map key"
          text="Google's map draws nothing without a key, and the repo holds none. To see the map, put GOOGLE_MAPS_API_KEY=your-key in .env.local, which is never committed, set androidMapsKeyIsSet in src/config/maps.ts to true, and build again."
        />
      )}
    </Element>
  );
}

// MARK: - PLC-05

/** A player of the clip, silent and looping, that reports its time four times a second. */
function useClipPlayer() {
  return useVideoPlayer(clip, player => {
    player.muted = true;
    player.loop = true;
    player.timeUpdateEventInterval = 0.25;
  });
}

export function VideoRow() {
  const colors = useColors();
  const [playing, setPlaying] = useState(false);
  const [seconds, setSeconds] = useState(0);
  // One player for each view: on Android a player shows in one view at a time.
  const withControls = useClipPlayer();
  const bare = useClipPlayer();

  useEffect(() => {
    for (const player of [withControls, bare]) {
      if (playing) {
        player.play();
      } else {
        player.pause();
      }
    }
  }, [playing, withControls, bare]);

  useEventListener(withControls, 'timeUpdate', event =>
    setSeconds(event.currentTime),
  );

  return (
    <Element
      id="PLC-05"
      title="Video"
      note={
        Platform.OS === 'ios'
          ? 'The clip bundled with the app, with no sound, played twice by expo-video. The pictures of a video are not views: AVPlayerViewController draws them into a layer of its own.'
          : "The clip bundled with the app, with no sound, played twice by expo-video. The pictures of a video are not views: Media3's PlayerView draws them into a SurfaceView of its own."
      }
    >
      <RunSwitch
        label="Play"
        value={playing}
        onValueChange={setPlaying}
        testID="PLC-05-playing"
      />
      <Caption>With the system's controls</Caption>
      <VideoView
        testID="PLC-05-controls"
        player={withControls}
        nativeControls
        contentFit="contain"
        style={[styles.video, { backgroundColor: colors.inverseSurface }]}
      />
      <Readout testID="PLC-05-time">{`time: ${seconds.toFixed(1)} s`}</Readout>
      <Caption>Without controls</Caption>
      <VideoView
        testID="PLC-05-bare"
        player={bare}
        nativeControls={false}
        contentFit="cover"
        style={[styles.video, { backgroundColor: colors.inverseSurface }]}
      />
    </Element>
  );
}

// MARK: - PLC-06

/**
 * expo-camera has no list of cameras, so the preview starts on the back camera and moves to the
 * front one when there is no back camera; with neither, it calls `onNone`. On Android a missing
 * camera is a mount error. On iOS the preview starts without one and reports it ready, so the
 * lenses of the side in use are checked once it is.
 */
function CameraPreview({ onNone }: { onNone: () => void }) {
  const camera = useRef<CameraView>(null);
  const [facing, setFacing] = useState<CameraType>('back');
  const [started, setStarted] = useState(false);
  const [found, setFound] = useState(false);

  const missing = useCallback(() => {
    if (facing === 'back') {
      setFacing('front');
    } else {
      onNone();
    }
  }, [facing, onNone]);

  useEffect(() => {
    if (!started) {
      return;
    }
    if (Platform.OS !== 'ios') {
      setFound(true);
      return;
    }
    let live = true;
    camera.current?.getAvailableLensesAsync().then(lenses => {
      if (!live) {
        return;
      }
      if (lenses.length > 0) {
        setFound(true);
      } else {
        missing();
      }
    });
    return () => {
      live = false;
    };
  }, [started, missing]);

  return (
    <>
      <View testID="PLC-06-preview" style={styles.preview} collapsable={false}>
        <CameraView
          ref={camera}
          style={StyleSheet.absoluteFill}
          facing={facing}
          onCameraReady={() => setStarted(true)}
          onMountError={missing}
        />
      </View>
      {found ? null : (
        <Readout testID="PLC-06-looking">Looking for a camera</Readout>
      )}
    </>
  );
}

export function CameraRow() {
  const [permission, requestPermission] = useCameraPermissions();
  const [on, setOn] = useState(false);
  const [noCamera, setNoCamera] = useState(false);
  const hasPermission = permission?.granted ?? false;
  // The system asks once only on iOS, and twice on Android; after that the answer is final.
  const refused =
    permission !== null && !hasPermission && !permission.canAskAgain;

  const markNoCamera = useCallback(() => setNoCamera(true), []);

  const start = async () => {
    const allowed = hasPermission || (await requestPermission()).granted;
    setOn(allowed);
  };

  return (
    <Element
      id="PLC-06"
      title="Camera preview"
      note="The camera's live picture from expo-camera, drawn into a view of its own: an AVCaptureVideoPreviewLayer on iOS, CameraX's PreviewView on Android. Nothing is taken or saved. The app asks for the camera only when Start is tapped."
    >
      {on && !noCamera ? (
        <>
          <CameraPreview onNone={markNoCamera} />
          <DemoButton
            title="Stop"
            testID="PLC-06-stop"
            onPress={() => setOn(false)}
          />
        </>
      ) : (
        <DemoButton
          title="Start the camera"
          testID="PLC-06-start"
          disabled={permission === null || refused}
          onPress={start}
        />
      )}
      {noCamera ? (
        <Notice
          testID="PLC-06-no-camera"
          title="No camera"
          text="This device has no camera. A simulator has none; an emulator has one only when its settings give it one."
        />
      ) : null}
      {refused ? (
        <Notice
          testID="PLC-06-refused"
          title="Camera not allowed"
          text="The camera was refused for this app. Allow it in the system settings to see the preview."
        />
      ) : null}
      <Readout testID="PLC-06-permission">{`permission: ${
        permission?.status ?? 'reading'
      }`}</Readout>
    </Element>
  );
}

// MARK: - PLC-07

export function LottieRow() {
  const colors = useColors();
  const [playing, setPlaying] = useState(false);
  const animation = useRef<LottieView>(null);

  useEffect(() => {
    if (playing) {
      animation.current?.play();
    } else {
      animation.current?.reset();
    }
  }, [playing]);

  return (
    <Element
      id="PLC-07"
      title="Lottie"
      note="The order-confirmed animation of the shop. Lottie reads a JSON file and draws every frame itself, in a view of its own."
    >
      <RunSwitch
        label="Play"
        value={playing}
        onValueChange={setPlaying}
        testID="PLC-07-playing"
      />
      <View
        style={[styles.lottie, { backgroundColor: colors.surfaceContainerLow }]}
        collapsable={false}
      >
        <LottieView
          testID="PLC-07-animation"
          ref={animation}
          source={confirmed}
          autoPlay={false}
          loop
          style={StyleSheet.absoluteFill}
        />
      </View>
    </Element>
  );
}

// MARK: - PLC-08

// Made-up numbers: the shop's orders on each day of one week, as in apps/ios.
const week = [
  { day: 'Mon', orders: 42 },
  { day: 'Tue', orders: 58 },
  { day: 'Wed', orders: 51 },
  { day: 'Thu', orders: 67 },
  { day: 'Fri', orders: 90 },
  { day: 'Sat', orders: 124 },
  { day: 'Sun', orders: 76 },
];

const shares = [
  { name: 'Dresses', value: 38, color: '#FF4B1F' },
  { name: 'Shirts', value: 22, color: '#2F6FEB' },
  { name: 'Bags', value: 18, color: '#1F6B8A' },
  { name: 'Other', value: 22, color: '#E0A100' },
];

export function ChartsRow() {
  const colors = useColors();
  const axisText = { color: colors.onSurfaceVariant, fontSize: 10 };
  const average = week.reduce((sum, day) => sum + day.orders, 0) / week.length;
  return (
    <Element
      id="PLC-08"
      title="Charts drawn by a library"
      note="The same made-up week of orders. react-native-gifted-charts draws with react-native-svg, so the recorder sees the library's SVG views, not bars and labels."
    >
      <Caption>LineChart</Caption>
      <View testID="PLC-08-line" collapsable={false}>
        <LineChart
          data={week.map(day => ({ value: day.orders, label: day.day }))}
          width={240}
          height={140}
          spacing={34}
          initialSpacing={12}
          color={colors.accent}
          thickness={3}
          dataPointsColor={colors.accent}
          noOfSections={4}
          maxValue={140}
          rulesColor={colors.outlineVariant}
          yAxisColor={colors.outline}
          xAxisColor={colors.outline}
          yAxisTextStyle={axisText}
          xAxisLabelTextStyle={axisText}
        />
      </View>
      <Caption>{`BarChart, with a line at the average, ${Math.round(
        average,
      )}`}</Caption>
      <View testID="PLC-08-bar" collapsable={false}>
        <BarChart
          data={week.map(day => ({
            value: day.orders,
            label: day.day,
            frontColor: day.orders === 124 ? colors.accent : colors.primary,
          }))}
          width={240}
          height={140}
          barWidth={20}
          spacing={13}
          barBorderRadius={4}
          noOfSections={4}
          maxValue={140}
          rulesColor={colors.outlineVariant}
          yAxisColor={colors.outline}
          xAxisColor={colors.outline}
          yAxisTextStyle={axisText}
          xAxisLabelTextStyle={axisText}
          showReferenceLine1
          referenceLine1Position={average}
          referenceLine1Config={{
            color: colors.onSurfaceVariant,
            dashWidth: 4,
          }}
        />
      </View>
      <Caption>PieChart, a donut: orders by category</Caption>
      <View testID="PLC-08-pie" style={styles.pieRow} collapsable={false}>
        <PieChart
          data={shares.map(share => ({
            value: share.value,
            color: share.color,
          }))}
          radius={64}
          donut
          innerRadius={36}
          innerCircleColor={colors.background}
        />
        <View style={styles.legend}>
          {shares.map(share => (
            <View key={share.name} style={styles.legendRow}>
              <View style={[styles.swatch, { backgroundColor: share.color }]} />
              <Text style={[type.bodySmall, { color: colors.onSurface }]}>
                {`${share.name} ${share.value}%`}
              </Text>
            </View>
          ))}
        </View>
      </View>
    </Element>
  );
}

const styles = StyleSheet.create({
  map: {
    alignSelf: 'stretch',
    height: 240,
    borderWidth: 1,
    borderRadius: radius.small,
    overflow: 'hidden',
  },
  video: {
    width: 288,
    height: 162,
    borderRadius: radius.small,
  },
  preview: {
    width: 288,
    height: 216,
    borderRadius: radius.small,
    overflow: 'hidden',
    backgroundColor: '#000000',
  },
  lottie: {
    width: 200,
    height: 200,
    borderRadius: radius.medium,
  },
  pieRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 20,
  },
  legend: {
    gap: 6,
  },
  legendRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  swatch: {
    width: 12,
    height: 12,
    borderRadius: 3,
  },
});

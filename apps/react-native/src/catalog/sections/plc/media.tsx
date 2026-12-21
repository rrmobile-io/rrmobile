import React, { useCallback, useEffect, useRef, useState } from 'react';
import {
  ImageRequireSource,
  Platform,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import LottieView from 'lottie-react-native';
import MapView, { Callout, Marker, Polyline } from 'react-native-maps';
import Video from 'react-native-video';
import {
  Camera,
  useCameraDevice,
  useCameraPermission,
  VisionCamera,
} from 'react-native-vision-camera';
import { BarChart, LineChart, PieChart } from 'react-native-gifted-charts';
import { Caption, Element, Readout } from '../../components/Element';
import { androidMapsKeyIsSet } from '../../../config/maps';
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
  const route = stores.map(store => ({
    latitude: store.latitude,
    longitude: store.longitude,
  }));
  return (
    <Element
      id="PLC-04"
      title="Map"
      note={
        Platform.OS === 'ios'
          ? "The shop's six stores on Apple's map, with a line between them and a callout. The map draws its own tiles and pins, and takes its own gestures."
          : "The shop's six stores on Google's map, with a line between them and a callout. The map draws its own tiles and pins, and takes its own gestures."
      }
    >
      {showMap ? (
        <View
          style={[styles.map, { borderColor: colors.outlineVariant }]}
          collapsable={false}
        >
          <MapView
            testID="PLC-04-map"
            style={StyleSheet.absoluteFill}
            initialRegion={storesRegion()}
          >
            {stores.map((store, index) => (
              <Marker
                key={store.id}
                identifier={store.id}
                coordinate={{
                  latitude: store.latitude,
                  longitude: store.longitude,
                }}
                title={index === 0 ? undefined : store.name}
                description={index === 0 ? undefined : store.street}
                pinColor={colors.accent}
              >
                {index === 0 ? (
                  // A callout of the app's own, made of React Native views.
                  <Callout tooltip={false}>
                    <View style={styles.callout}>
                      <Text style={type.titleSmall}>{store.name}</Text>
                      <Text style={type.bodySmall}>{store.street}</Text>
                      <Text
                        style={type.bodySmall}
                      >{`Open ${store.hours}`}</Text>
                    </View>
                  </Callout>
                ) : null}
              </Marker>
            ))}
            <Polyline
              coordinates={route}
              strokeColor={colors.accent}
              strokeWidth={3}
            />
          </MapView>
        </View>
      ) : (
        <Notice
          testID="PLC-04-no-key"
          title="No map key"
          text="Google's map draws nothing without a key, and the repo holds none. To see the map, put MAPS_API_KEY=your-key in android/local.properties, which is never committed, set androidMapsKeyIsSet in src/config/maps.ts to true, and build again."
        />
      )}
    </Element>
  );
}

// MARK: - PLC-05

export function VideoRow() {
  const colors = useColors();
  const [playing, setPlaying] = useState(false);
  const [seconds, setSeconds] = useState(0);
  return (
    <Element
      id="PLC-05"
      title="Video"
      note="The clip bundled with the app, with no sound, played twice. The pictures of a video are not views: each player draws them into a surface of its own."
    >
      <RunSwitch
        label="Play"
        value={playing}
        onValueChange={setPlaying}
        testID="PLC-05-playing"
      />
      <Caption>With the system's controls</Caption>
      <Video
        testID="PLC-05-controls"
        source={clip}
        paused={!playing}
        controls
        muted
        repeat
        resizeMode="contain"
        onProgress={event => setSeconds(event.currentTime)}
        style={[styles.video, { backgroundColor: colors.inverseSurface }]}
      />
      <Readout testID="PLC-05-time">{`time: ${seconds.toFixed(1)} s`}</Readout>
      <Caption>Without controls</Caption>
      <Video
        testID="PLC-05-bare"
        source={clip}
        paused={!playing}
        muted
        repeat
        resizeMode="cover"
        style={[styles.video, { backgroundColor: colors.inverseSurface }]}
      />
    </Element>
  );
}

// MARK: - PLC-06

function CameraPreview({ onNone }: { onNone: () => void }) {
  const back = useCameraDevice('back');
  const front = useCameraDevice('front');
  const device = back ?? front;
  const [count, setCount] = useState<number | null>(null);

  // The device hooks return nothing while the list of cameras is still loading, so the row asks
  // for the list itself to tell "loading" from "no camera".
  useEffect(() => {
    let live = true;
    VisionCamera.createDeviceFactory().then(factory => {
      if (live) {
        setCount(factory.cameraDevices.length);
      }
    });
    return () => {
      live = false;
    };
  }, []);

  useEffect(() => {
    if (count === 0) {
      onNone();
    }
  }, [count, onNone]);

  if (device === undefined) {
    return <Readout testID="PLC-06-looking">Looking for a camera</Readout>;
  }
  return (
    <View testID="PLC-06-preview" style={styles.preview} collapsable={false}>
      <Camera style={StyleSheet.absoluteFill} device={device} isActive />
    </View>
  );
}

export function CameraRow() {
  const { hasPermission, canRequestPermission, requestPermission, status } =
    useCameraPermission();
  const [on, setOn] = useState(false);
  const [noCamera, setNoCamera] = useState(false);

  const markNoCamera = useCallback(() => setNoCamera(true), []);

  const start = async () => {
    const allowed = hasPermission || (await requestPermission());
    setOn(allowed);
  };

  return (
    <Element
      id="PLC-06"
      title="Camera preview"
      note="The camera's live picture, drawn by the camera into a view of its own. Nothing is taken or saved. The app asks for the camera only when Start is tapped."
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
          disabled={!hasPermission && !canRequestPermission}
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
      {!hasPermission && !canRequestPermission ? (
        <Notice
          testID="PLC-06-refused"
          title="Camera not allowed"
          text="The camera was refused for this app. Allow it in the system settings to see the preview."
        />
      ) : null}
      <Readout testID="PLC-06-permission">{`permission: ${status}`}</Readout>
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
  callout: {
    padding: 4,
    gap: 2,
    minWidth: 160,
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

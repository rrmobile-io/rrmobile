import React from 'react';
import { ScrollView, StyleSheet, Text } from 'react-native';
import { Image } from 'expo-image';
import Animated from 'react-native-reanimated';
import type { CatalogDemo } from '../../sections';
import { productImage } from '../../../data/demoImages';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';

// The photos of row ANI-07, three products of the shop, and the screens they open. A photo in
// the list and the photo on its screen carry the same sharedTransitionTag, so Reanimated moves
// one into the other.

export const sharedPhotos = [
  { id: 'ANI-07-photo-1', product: 1, name: 'Polka Bloom Dress', price: '$89' },
  {
    id: 'ANI-07-photo-2',
    product: 14,
    name: 'Cherry Patent Pumps',
    price: '$129',
  },
  {
    id: 'ANI-07-photo-3',
    product: 19,
    name: 'Gradient Aviators',
    price: '$59',
  },
];

export function sharedTag(id: string): string {
  return `${id}-shared`;
}

/** expo-image's view, made animatable so a sharedTransitionTag can move it. */
export const AnimatedImage = Animated.createAnimatedComponent(Image);

function detailScreen(photo: (typeof sharedPhotos)[number]) {
  return function SharedPhotoScreen() {
    const colors = useColors();
    return (
      <ScrollView
        testID={photo.id}
        style={{ backgroundColor: colors.background }}
        contentContainerStyle={styles.page}
        contentInsetAdjustmentBehavior="automatic"
      >
        <AnimatedImage
          testID={`${photo.id}-detail`}
          source={{ uri: productImage(photo.product) }}
          sharedTransitionTag={sharedTag(photo.id)}
          style={[
            styles.photo,
            { backgroundColor: colors.surfaceContainerHigh },
          ]}
        />
        <Text style={[type.headlineSmall, { color: colors.onSurface }]}>
          {photo.name}
        </Text>
        <Text style={[type.titleMedium, { color: colors.onSurfaceVariant }]}>
          {photo.price}
        </Text>
        <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
          Go back, and the photo moves into its place in the list.
        </Text>
      </ScrollView>
    );
  };
}

export const sharedPhotoDemos: Record<string, CatalogDemo> = Object.fromEntries(
  sharedPhotos.map(photo => [
    photo.id,
    { title: photo.name, screen: detailScreen(photo) },
  ]),
);

const styles = StyleSheet.create({
  page: {
    padding: 20,
    gap: 8,
  },
  photo: {
    width: '100%',
    aspectRatio: 1,
    borderRadius: radius.large,
    marginBottom: 8,
  },
});

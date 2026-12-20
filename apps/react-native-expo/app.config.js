// app.json holds the app's config. This file adds the Google Maps key that expo-maps needs on
// Android, from GOOGLE_MAPS_API_KEY in the environment or in .env.local, which is never
// committed. Without a key the maps show a "No map key" notice; iOS uses Apple's maps, which need
// none.
module.exports = ({ config }) => {
  const apiKey = process.env.GOOGLE_MAPS_API_KEY;
  if (!apiKey) {
    return config;
  }
  return {
    ...config,
    android: {
      ...config.android,
      config: { ...config.android?.config, googleMaps: { apiKey } },
    },
  };
};

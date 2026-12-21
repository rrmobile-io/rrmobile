// https://docs.expo.dev/guides/using-eslint/
const { defineConfig } = require('eslint/config');
const expoConfig = require('eslint-config-expo/flat');

module.exports = defineConfig([
  expoConfig,
  {
    ignores: ['dist/*', 'android/*', 'ios/*', '.expo/*'],
  },
  {
    // The code is apps/react-native's, which its own ESLint config (@react-native/eslint-config)
    // checks. These rules are not in that config: the React Compiler's rules, which this app does
    // not use (experiments.reactCompiler is off in app.json), and two rules about JSX text and
    // component names that the bare app does not follow. Turning them off keeps the two apps'
    // code the same.
    rules: {
      'react-hooks/refs': 'off',
      'react-hooks/immutability': 'off',
      'react-hooks/purity': 'off',
      'react-hooks/set-state-in-effect': 'off',
      'react-hooks/use-memo': 'off',
      'react/no-unescaped-entities': 'off',
      'react/display-name': 'off',
    },
  },
]);

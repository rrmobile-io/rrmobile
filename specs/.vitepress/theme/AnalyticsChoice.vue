<!-- The website's footer has the same line. /analytics.js opens the question again when its button is pressed. -->
<template>
  <p class="analytics-choice">
    This site counts visits with Google Analytics, and sets its cookies, only if you accept.
    <button type="button" data-analytics-choice>Change your choice</button>.
  </p>
</template>

<style scoped>
.analytics-choice {
  margin-top: 32px;
  color: var(--vp-c-text-2);
  font-size: 12px;
  line-height: 20px;
}
.analytics-choice button {
  color: inherit;
  font-size: inherit;
  text-decoration: underline;
  text-underline-offset: 2px;
}
.analytics-choice button:hover {
  color: var(--vp-c-brand-1);
}
</style>

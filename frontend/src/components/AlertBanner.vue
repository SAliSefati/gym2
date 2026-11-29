<script setup lang="ts">
withDefaults(
  defineProps<{
    tone?: 'error' | 'success' | 'info'
    message?: string
  }>(),
  { tone: 'info', message: '' },
)
</script>

<template>
  <div
    v-if="message"
    class="alert"
    :class="`alert--${tone}`"
    :role="tone === 'error' ? 'alert' : 'status'"
    aria-live="polite"
  >
    <span>{{ message }}</span>
    <slot />
  </div>
</template>

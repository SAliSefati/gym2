<script setup lang="ts">
import { computed } from 'vue'

import { messages } from '@/locales/fa-IR'
import { passwordStrength } from '@/utils/validation'

const props = defineProps<{ password: string }>()

const strength = computed(() => passwordStrength(props.password))
const bars = [1, 2, 3, 4]
</script>

<template>
  <div v-if="password" class="strength" :data-score="strength.score">
    <div class="strength__bars" aria-hidden="true">
      <span
        v-for="bar in bars"
        :key="bar"
        class="strength__bar"
        :class="{ 'strength__bar--filled': bar <= strength.score }"
      />
    </div>
    <p class="strength__label">
      {{ messages.auth.strengthLabel }}:
      <strong>{{ strength.label }}</strong>
    </p>
  </div>
</template>

<style scoped>
.strength {
  margin-block: -6px var(--space-4);
}

.strength__bars {
  display: flex;
  gap: 6px;
}

.strength__bar {
  height: 5px;
  flex: 1;
  border-radius: 999px;
  background-color: var(--color-border);
}

.strength[data-score='1'] .strength__bar--filled {
  background-color: #dc2626;
}

.strength[data-score='2'] .strength__bar--filled {
  background-color: var(--color-accent);
}

.strength[data-score='3'] .strength__bar--filled,
.strength[data-score='4'] .strength__bar--filled {
  background-color: var(--color-primary);
}

.strength__label {
  margin-block-start: 4px;
  font-size: 0.78rem;
  color: var(--color-ink-muted);
}
</style>

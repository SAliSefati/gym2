<script setup lang="ts">
import { computed } from 'vue'

const props = withDefaults(
  defineProps<{
    variant?: 'primary' | 'ghost' | 'danger'
    type?: 'button' | 'submit' | 'reset'
    block?: boolean
    loading?: boolean
    disabled?: boolean
    loadingLabel?: string
  }>(),
  { variant: 'primary', type: 'button', block: false, loading: false, disabled: false },
)

const classes = computed(() => [
  'btn',
  `btn--${props.variant}`,
  { 'btn--block': props.block },
])

const isDisabled = computed(() => props.disabled || props.loading)
</script>

<template>
  <button :type="type" :class="classes" :disabled="isDisabled" :aria-busy="loading">
    <span v-if="loading" class="btn__spinner" aria-hidden="true" />
    <span><slot>{{ loading && loadingLabel ? loadingLabel : '' }}</slot></span>
  </button>
</template>

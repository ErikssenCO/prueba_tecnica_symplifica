<script setup lang="ts">
defineProps<{
  variant: 'loading' | 'error' | 'empty'
  title: string
  description?: string
}>()
</script>

<template>
  <div
    class="flex flex-col items-center justify-center gap-3 rounded-xl border border-dashed px-6 py-16 text-center"
    :class="{
      'border-slate-200 bg-white text-slate-500': variant === 'loading' || variant === 'empty',
      'border-red-200 bg-red-50 text-red-700': variant === 'error',
    }"
  >
    <svg
      v-if="variant === 'loading'"
      class="h-8 w-8 animate-spin text-slate-400"
      viewBox="0 0 24 24"
      fill="none"
    >
      <circle cx="12" cy="12" r="10" stroke="currentColor" stroke-width="3" opacity="0.25" />
      <path
        d="M22 12a10 10 0 0 1-10 10"
        stroke="currentColor"
        stroke-width="3"
        stroke-linecap="round"
      />
    </svg>
    <svg
      v-else-if="variant === 'error'"
      class="h-8 w-8"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      stroke-width="2"
    >
      <circle cx="12" cy="12" r="10" />
      <path d="M12 8v4" stroke-linecap="round" />
      <path d="M12 16h.01" stroke-linecap="round" />
    </svg>
    <svg
      v-else
      class="h-8 w-8 text-slate-400"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      stroke-width="2"
    >
      <path d="M3 7h18M3 12h18M3 17h18" stroke-linecap="round" />
    </svg>

    <div>
      <p class="text-base font-medium" :class="variant === 'error' ? 'text-red-800' : 'text-slate-700'">
        {{ title }}
      </p>
      <p v-if="description" class="mt-1 text-sm">{{ description }}</p>
    </div>
  </div>
</template>

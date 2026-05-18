<script setup lang="ts">
import { RouterLink, useRoute, useRouter } from 'vue-router'
import { computed } from 'vue'
import { useAuth } from '../composables/useAuth'

const route = useRoute()
const router = useRouter()
const { user, isAuthenticated, clearSession } = useAuth()

const links = [
  { to: '/employees', label: 'Empleados' },
]

const isActive = computed(() => (to: string) => route.path.startsWith(to))

const initials = computed(() => {
  const source = user.value?.name || user.value?.email || ''
  return source
    .split(/[\s@.]+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((part) => part[0]?.toUpperCase() ?? '')
    .join('')
})

function onLogout() {
  clearSession()
  router.push({ name: 'login' })
}
</script>

<template>
  <header class="border-b border-slate-200 bg-white">
    <div class="mx-auto flex max-w-6xl items-center justify-between px-6 py-4">
      <RouterLink to="/" class="flex items-center gap-2 text-slate-900">
        <span
          class="flex h-8 w-8 items-center justify-center rounded-md bg-indigo-600 text-sm font-bold text-white"
        >S</span>
        <span class="text-base font-semibold tracking-tight">Symplifica</span>
      </RouterLink>

      <nav v-if="isAuthenticated" class="flex items-center gap-1">
        <RouterLink
          v-for="link in links"
          :key="link.to"
          :to="link.to"
          class="rounded-md px-3 py-1.5 text-sm font-medium transition"
          :class="
            isActive(link.to)
              ? 'bg-indigo-50 text-indigo-700'
              : 'text-slate-600 hover:bg-slate-100 hover:text-slate-900'
          "
        >
          {{ link.label }}
        </RouterLink>
      </nav>

      <div v-if="isAuthenticated" class="flex items-center gap-3">
        <div class="flex items-center gap-2">
          <div
            class="flex h-8 w-8 items-center justify-center rounded-full bg-indigo-100 text-xs font-semibold text-indigo-700"
          >
            {{ initials }}
          </div>
          <div class="hidden text-right sm:block">
            <p class="text-sm font-medium text-slate-900">{{ user?.name }}</p>
            <p class="text-xs text-slate-500">{{ user?.email }}</p>
          </div>
        </div>
        <button
          type="button"
          @click="onLogout"
          class="rounded-md border border-slate-200 px-3 py-1.5 text-sm font-medium text-slate-700 transition hover:bg-slate-50"
        >
          Salir
        </button>
      </div>
    </div>
  </header>
</template>

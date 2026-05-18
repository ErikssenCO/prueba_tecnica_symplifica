<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, reactive, ref } from 'vue'
import axios from 'axios'
import { benefitsService } from '../services/benefitsService'
import type { Benefit } from '../types/benefit'

const props = defineProps<{
  employeeId: number
  employeeName?: string
  benefit?: Benefit
}>()

const emit = defineEmits<{
  close: []
  saved: [benefit: Benefit, mode: 'create' | 'update']
}>()

const isEdit = computed(() => Boolean(props.benefit))

const form = reactive({
  name: props.benefit?.name ?? '',
  value: props.benefit ? Number(props.benefit.value) : 0,
})

const submitting = ref(false)
const generalError = ref<string | null>(null)
const validationDetails = ref<string[]>([])

interface ApiError {
  error?: {
    message?: string
    details?: string[]
  }
}

async function submit() {
  if (submitting.value) return
  generalError.value = null
  validationDetails.value = []
  submitting.value = true
  try {
    const payload = {
      employee_id: props.employeeId,
      name: form.name.trim(),
      value: Number(form.value),
    }
    if (isEdit.value && props.benefit) {
      const updated = await benefitsService.update(props.benefit.id, payload)
      emit('saved', updated, 'update')
    } else {
      const created = await benefitsService.create(payload)
      emit('saved', created, 'create')
    }
  } catch (err) {
    if (axios.isAxiosError(err) && err.response?.status === 422) {
      const payload = err.response.data as ApiError
      validationDetails.value = payload.error?.details ?? []
      generalError.value = payload.error?.message ?? 'Errores de validación'
    } else {
      generalError.value =
        err instanceof Error ? err.message : 'No se pudo guardar el beneficio'
    }
  } finally {
    submitting.value = false
  }
}

function close() {
  if (submitting.value) return
  emit('close')
}

function onKeydown(e: KeyboardEvent) {
  if (e.key === 'Escape') close()
}

onMounted(() => {
  document.addEventListener('keydown', onKeydown)
  document.body.style.overflow = 'hidden'
})
onBeforeUnmount(() => {
  document.removeEventListener('keydown', onKeydown)
  document.body.style.overflow = ''
})
</script>

<template>
  <Teleport to="body">
    <div
      class="fixed inset-0 z-50 flex items-center justify-center p-4"
      role="dialog"
      aria-modal="true"
      aria-labelledby="benefit-form-title"
    >
      <div class="absolute inset-0 bg-slate-900/40 backdrop-blur-sm" @click="close" />

      <form
        @submit.prevent="submit"
        class="relative w-full max-w-md overflow-hidden rounded-2xl bg-white shadow-2xl"
      >
        <header class="border-b border-slate-100 px-6 py-4">
          <h2 id="benefit-form-title" class="text-lg font-semibold text-slate-900">
            {{ isEdit ? 'Editar beneficio' : 'Nuevo beneficio' }}
          </h2>
          <p class="mt-1 text-sm text-slate-500">
            {{ isEdit ? 'Modifica los datos del beneficio de' : 'Se asociará a' }}
            <span class="font-medium text-slate-700">
              {{ employeeName ?? `empleado #${employeeId}` }}
            </span>.
          </p>
        </header>

        <div class="space-y-4 px-6 py-5">
          <div>
            <label for="ben-name" class="block text-sm font-medium text-slate-700">
              Nombre del beneficio
            </label>
            <input
              id="ben-name"
              v-model="form.name"
              type="text"
              required
              maxlength="150"
              autofocus
              autocomplete="off"
              placeholder="Seguro médico premium"
              class="mt-1 block w-full rounded-lg border border-slate-200 px-3 py-2 text-sm text-slate-900 shadow-sm transition focus:border-indigo-400 focus:outline-none focus:ring-2 focus:ring-indigo-100"
            />
          </div>

          <div>
            <label for="ben-value" class="block text-sm font-medium text-slate-700">
              Valor (COP)
            </label>
            <input
              id="ben-value"
              v-model.number="form.value"
              type="number"
              required
              min="0"
              step="0.01"
              placeholder="850000"
              class="mt-1 block w-full rounded-lg border border-slate-200 px-3 py-2 text-sm tabular-nums text-slate-900 shadow-sm transition focus:border-indigo-400 focus:outline-none focus:ring-2 focus:ring-indigo-100"
            />
          </div>

          <div
            v-if="generalError"
            class="rounded-md bg-red-50 px-3 py-2 text-sm text-red-700"
          >
            <p class="font-medium">{{ generalError }}</p>
            <ul
              v-if="validationDetails.length"
              class="mt-1 list-inside list-disc space-y-0.5 text-xs text-red-600"
            >
              <li v-for="detail in validationDetails" :key="detail">{{ detail }}</li>
            </ul>
          </div>
        </div>

        <footer class="flex items-center justify-end gap-2 border-t border-slate-100 bg-slate-50 px-6 py-3">
          <button
            type="button"
            @click="close"
            :disabled="submitting"
            class="rounded-lg px-3 py-2 text-sm font-medium text-slate-700 transition hover:bg-slate-100 disabled:opacity-50"
          >
            Cancelar
          </button>
          <button
            type="submit"
            :disabled="submitting"
            class="inline-flex items-center gap-2 rounded-lg bg-indigo-600 px-4 py-2 text-sm font-semibold text-white shadow-sm transition hover:bg-indigo-700 disabled:cursor-not-allowed disabled:opacity-50"
          >
            <svg
              v-if="submitting"
              class="h-4 w-4 animate-spin"
              viewBox="0 0 24 24"
              fill="none"
            >
              <circle cx="12" cy="12" r="10" stroke="currentColor" stroke-width="3" opacity="0.25" />
              <path d="M22 12a10 10 0 0 1-10 10" stroke="currentColor" stroke-width="3" stroke-linecap="round" />
            </svg>
            {{ submitting ? 'Guardando…' : isEdit ? 'Guardar cambios' : 'Crear beneficio' }}
          </button>
        </footer>
      </form>
    </div>
  </Teleport>
</template>

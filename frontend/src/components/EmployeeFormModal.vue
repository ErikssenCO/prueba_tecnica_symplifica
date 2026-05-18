<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, reactive, ref } from 'vue'
import axios from 'axios'
import { employeesService } from '../services/employeesService'
import type { Employee, EmployeeInput } from '../types/employee'
import { COLOMBIAN_CITIES } from '../constants/colombianCities'

const props = defineProps<{
  employee?: Employee
}>()

const emit = defineEmits<{
  close: []
  saved: [employee: Employee, mode: 'create' | 'update']
}>()

const isEdit = computed(() => Boolean(props.employee))

const form = reactive<EmployeeInput>({
  nombre: props.employee?.nombre ?? '',
  cargo: props.employee?.cargo ?? '',
  salario: props.employee ? Number(props.employee.salario) : 0,
  ciudad: props.employee?.ciudad ?? '',
})

const submitting = ref(false)
const generalError = ref<string | null>(null)
const fieldErrors = reactive<Record<string, string>>({})

interface ApiValidationError {
  message?: string
  fieldErrors?: { field: string; message: string }[]
}

function clearErrors() {
  generalError.value = null
  for (const k of Object.keys(fieldErrors)) delete fieldErrors[k]
}

async function submit() {
  if (submitting.value) return
  clearErrors()
  submitting.value = true
  try {
    const payload: EmployeeInput = {
      nombre: form.nombre.trim(),
      cargo: form.cargo.trim(),
      ciudad: form.ciudad.trim(),
      salario: Number(form.salario),
    }
    if (isEdit.value && props.employee) {
      const updated = await employeesService.update(props.employee.id, payload)
      emit('saved', updated, 'update')
    } else {
      const created = await employeesService.create(payload)
      emit('saved', created, 'create')
    }
  } catch (err) {
    if (axios.isAxiosError(err) && err.response?.status === 400) {
      const payload = err.response.data as ApiValidationError
      if (payload.fieldErrors?.length) {
        for (const fe of payload.fieldErrors) fieldErrors[fe.field] = fe.message
      }
      generalError.value = payload.message ?? 'Hay errores de validación.'
    } else {
      generalError.value =
        err instanceof Error ? err.message : 'No se pudo guardar el empleado'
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
      aria-labelledby="employee-form-title"
    >
      <div class="absolute inset-0 bg-slate-900/40 backdrop-blur-sm" @click="close" />

      <form
        @submit.prevent="submit"
        class="relative w-full max-w-md overflow-hidden rounded-2xl bg-white shadow-2xl"
      >
        <header class="border-b border-slate-100 px-6 py-4">
          <h2 id="employee-form-title" class="text-lg font-semibold text-slate-900">
            {{ isEdit ? 'Editar empleado' : 'Nuevo empleado' }}
          </h2>
          <p class="mt-1 text-sm text-slate-500">
            {{
              isEdit
                ? 'Modifica los datos del empleado en el servicio de empleados.'
                : 'Crea un registro en el servicio de empleados.'
            }}
          </p>
        </header>

        <div class="space-y-4 px-6 py-5">
          <div>
            <label for="emp-nombre" class="block text-sm font-medium text-slate-700">
              Nombre
            </label>
            <input
              id="emp-nombre"
              v-model="form.nombre"
              type="text"
              required
              maxlength="150"
              autofocus
              autocomplete="off"
              placeholder="Ana López"
              class="mt-1 block w-full rounded-lg border px-3 py-2 text-sm text-slate-900 shadow-sm transition focus:outline-none focus:ring-2 focus:ring-indigo-100"
              :class="
                fieldErrors.nombre
                  ? 'border-red-300 focus:border-red-400'
                  : 'border-slate-200 focus:border-indigo-400'
              "
            />
            <p v-if="fieldErrors.nombre" class="mt-1 text-xs text-red-600">
              {{ fieldErrors.nombre }}
            </p>
          </div>

          <div>
            <label for="emp-cargo" class="block text-sm font-medium text-slate-700">
              Cargo
            </label>
            <input
              id="emp-cargo"
              v-model="form.cargo"
              type="text"
              required
              maxlength="150"
              autocomplete="off"
              placeholder="Backend Engineer"
              class="mt-1 block w-full rounded-lg border px-3 py-2 text-sm text-slate-900 shadow-sm transition focus:outline-none focus:ring-2 focus:ring-indigo-100"
              :class="
                fieldErrors.cargo
                  ? 'border-red-300 focus:border-red-400'
                  : 'border-slate-200 focus:border-indigo-400'
              "
            />
            <p v-if="fieldErrors.cargo" class="mt-1 text-xs text-red-600">
              {{ fieldErrors.cargo }}
            </p>
          </div>

          <div class="grid grid-cols-2 gap-3">
            <div>
              <label for="emp-salario" class="block text-sm font-medium text-slate-700">
                Salario
              </label>
              <input
                id="emp-salario"
                v-model.number="form.salario"
                type="number"
                required
                min="0"
                step="0.01"
                placeholder="3500000"
                class="mt-1 block w-full rounded-lg border px-3 py-2 text-sm tabular-nums text-slate-900 shadow-sm transition focus:outline-none focus:ring-2 focus:ring-indigo-100"
                :class="
                  fieldErrors.salario
                    ? 'border-red-300 focus:border-red-400'
                    : 'border-slate-200 focus:border-indigo-400'
                "
              />
              <p v-if="fieldErrors.salario" class="mt-1 text-xs text-red-600">
                {{ fieldErrors.salario }}
              </p>
            </div>

            <div>
              <label for="emp-ciudad" class="block text-sm font-medium text-slate-700">
                Ciudad
              </label>
              <select
                id="emp-ciudad"
                v-model="form.ciudad"
                required
                class="mt-1 block w-full rounded-lg border bg-white px-3 py-2 text-sm text-slate-900 shadow-sm transition focus:outline-none focus:ring-2 focus:ring-indigo-100"
                :class="
                  fieldErrors.ciudad
                    ? 'border-red-300 focus:border-red-400'
                    : 'border-slate-200 focus:border-indigo-400'
                "
              >
                <option value="" disabled>Selecciona una ciudad</option>
                <option v-for="city in COLOMBIAN_CITIES" :key="city" :value="city">
                  {{ city }}
                </option>
              </select>
              <p v-if="fieldErrors.ciudad" class="mt-1 text-xs text-red-600">
                {{ fieldErrors.ciudad }}
              </p>
            </div>
          </div>

          <p
            v-if="generalError && Object.keys(fieldErrors).length === 0"
            class="rounded-md bg-red-50 px-3 py-2 text-sm text-red-700"
          >
            {{ generalError }}
          </p>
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
            {{ submitting ? 'Guardando…' : isEdit ? 'Guardar cambios' : 'Crear empleado' }}
          </button>
        </footer>
      </form>
    </div>
  </Teleport>
</template>

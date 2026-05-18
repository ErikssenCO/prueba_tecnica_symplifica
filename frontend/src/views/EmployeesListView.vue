<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { employeesService } from '../services/employeesService'
import type { Employee } from '../types/employee'
import { formatCurrency } from '../composables/useCurrency'
import StateMessage from '../components/StateMessage.vue'
import EmployeeFormModal from '../components/EmployeeFormModal.vue'

const router = useRouter()

const employees = ref<Employee[]>([])
const loading = ref(false)
const error = ref<string | null>(null)
const search = ref('')
const showCreateModal = ref(false)

function onSaved(employee: Employee) {
  employees.value = [employee, ...employees.value]
  showCreateModal.value = false
}

const filtered = computed<Employee[]>(() => {
  const q = search.value.trim().toLowerCase()
  if (!q) return employees.value
  return employees.value.filter((e) =>
    [e.nombre, e.cargo, e.ciudad].some((field) => field.toLowerCase().includes(q)),
  )
})

async function load() {
  loading.value = true
  error.value = null
  try {
    employees.value = await employeesService.list()
  } catch (err) {
    error.value =
      err instanceof Error
        ? err.message
        : 'No se pudo cargar la lista de empleados'
  } finally {
    loading.value = false
  }
}

function initials(name: string): string {
  return name
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((p) => p[0]?.toUpperCase() ?? '')
    .join('')
}

onMounted(load)
</script>

<template>
  <section class="mx-auto max-w-6xl px-6 py-10">
    <header class="mb-8 flex flex-wrap items-end justify-between gap-4">
      <div>
        <h1 class="text-2xl font-semibold tracking-tight text-slate-900">Empleados</h1>
        <p class="mt-1 text-sm text-slate-500">
          Listado de empleados registrados en el servicio.
        </p>
      </div>

      <div class="flex items-center gap-3">
        <div class="relative">
          <svg
            class="absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-slate-400"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="2"
          >
            <circle cx="11" cy="11" r="7" />
            <path d="m21 21-4.3-4.3" stroke-linecap="round" />
          </svg>
          <input
            v-model="search"
            type="search"
            placeholder="Buscar nombre, cargo o ciudad"
            class="w-72 rounded-lg border border-slate-200 bg-white py-2 pl-9 pr-3 text-sm text-slate-700 shadow-sm transition focus:border-indigo-400 focus:outline-none focus:ring-2 focus:ring-indigo-100"
          />
        </div>

        <button
          type="button"
          @click="load"
          :disabled="loading"
          class="inline-flex items-center gap-2 rounded-lg border border-slate-200 bg-white px-3 py-2 text-sm font-medium text-slate-700 shadow-sm transition hover:bg-slate-50 disabled:opacity-50"
        >
          <svg
            class="h-4 w-4"
            :class="{ 'animate-spin': loading }"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="2"
          >
            <path d="M21 12a9 9 0 1 1-3-6.7" stroke-linecap="round" />
            <path d="M21 4v5h-5" stroke-linecap="round" stroke-linejoin="round" />
          </svg>
          Recargar
        </button>

        <button
          type="button"
          @click="showCreateModal = true"
          class="inline-flex items-center gap-2 rounded-lg bg-indigo-600 px-3 py-2 text-sm font-semibold text-white shadow-sm transition hover:bg-indigo-700"
        >
          <svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
            <path d="M12 5v14M5 12h14" stroke-linecap="round" />
          </svg>
          Nuevo empleado
        </button>
      </div>
    </header>

    <EmployeeFormModal
      v-if="showCreateModal"
      @close="showCreateModal = false"
      @saved="onSaved"
    />

    <StateMessage
      v-if="loading && employees.length === 0"
      variant="loading"
      title="Cargando empleados…"
    />

    <StateMessage
      v-else-if="error"
      variant="error"
      title="No pudimos cargar los empleados"
      :description="error"
    />

    <StateMessage
      v-else-if="filtered.length === 0 && search"
      variant="empty"
      title="Sin resultados"
      :description="`No hay empleados que coincidan con “${search}”.`"
    />

    <StateMessage
      v-else-if="employees.length === 0"
      variant="empty"
      title="Aún no hay empleados"
      description="Cuando el servicio devuelva registros, aparecerán aquí."
    />

    <div
      v-else
      class="overflow-hidden rounded-xl border border-slate-200 bg-white shadow-sm"
    >
      <div class="flex items-center justify-between border-b border-slate-100 px-5 py-3">
        <p class="text-xs font-medium uppercase tracking-wide text-slate-500">
          {{ filtered.length }} de {{ employees.length }} empleados
        </p>
      </div>

      <div class="overflow-x-auto">
        <table class="min-w-full divide-y divide-slate-100 text-sm">
          <thead class="bg-slate-50">
            <tr class="text-left text-xs font-medium uppercase tracking-wide text-slate-500">
              <th class="px-5 py-3">Empleado</th>
              <th class="px-5 py-3">Cargo</th>
              <th class="px-5 py-3">Ciudad</th>
              <th class="px-5 py-3 text-right">Salario</th>
              <th class="w-10 px-5 py-3"></th>
            </tr>
          </thead>
          <tbody class="divide-y divide-slate-100">
            <tr
              v-for="employee in filtered"
              :key="employee.id"
              @click="router.push({ name: 'employee-detail', params: { id: employee.id } })"
              class="group cursor-pointer transition hover:bg-slate-50"
            >
              <td class="px-5 py-3">
                <div class="flex items-center gap-3">
                  <div
                    class="flex h-9 w-9 items-center justify-center rounded-full bg-indigo-100 text-xs font-semibold text-indigo-700"
                  >
                    {{ initials(employee.nombre) }}
                  </div>
                  <div>
                    <p class="font-medium text-slate-900">{{ employee.nombre }}</p>
                    <p class="text-xs text-slate-500">ID #{{ employee.id }}</p>
                  </div>
                </div>
              </td>
              <td class="px-5 py-3 text-slate-700">{{ employee.cargo }}</td>
              <td class="px-5 py-3 text-slate-700">{{ employee.ciudad }}</td>
              <td class="px-5 py-3 text-right font-medium tabular-nums text-slate-900">
                {{ formatCurrency(employee.salario) }}
              </td>
              <td class="px-5 py-3 text-right">
                <svg
                  class="ml-auto h-4 w-4 text-slate-300 transition group-hover:text-indigo-500"
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  stroke-width="2"
                >
                  <path d="m9 18 6-6-6-6" stroke-linecap="round" stroke-linejoin="round" />
                </svg>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
  </section>
</template>

<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import { useRoute, RouterLink } from 'vue-router'
import axios from 'axios'
import { benefitsService } from '../services/benefitsService'
import { employeesService } from '../services/employeesService'
import type { Benefit, EmployeeBenefitsResponse } from '../types/benefit'
import type { Employee } from '../types/employee'
import { formatCurrency } from '../composables/useCurrency'
import StateMessage from '../components/StateMessage.vue'
import BenefitFormModal from '../components/BenefitFormModal.vue'
import EmployeeFormModal from '../components/EmployeeFormModal.vue'
import ConfirmDialog from '../components/ConfirmDialog.vue'

const route = useRoute()

const data = ref<EmployeeBenefitsResponse | null>(null)
const loading = ref(false)
const error = ref<string | null>(null)
const notFound = ref(false)

type FormState = { open: false } | { open: true; benefit: Benefit | null }
const formState = ref<FormState>({ open: false })

const deletingBenefit = ref<Benefit | null>(null)
const deleteLoading = ref(false)
const actionError = ref<string | null>(null)

const editingEmployee = ref<Employee | null>(null)
const editEmployeeLoading = ref(false)

const employeeId = computed(() => route.params.id as string)

const totalBenefits = computed(() => {
  if (!data.value) return 0
  return data.value.benefits.reduce((acc, b) => acc + Number(b.value || 0), 0)
})

const osmUrl = computed(() => {
  const loc = data.value?.employee.location
  if (!loc) return null
  return `https://www.openstreetmap.org/?mlat=${loc.lat}&mlon=${loc.lon}#map=14/${loc.lat}/${loc.lon}`
})

async function load() {
  loading.value = true
  error.value = null
  notFound.value = false
  data.value = null
  try {
    data.value = await benefitsService.getEmployeeBenefits(employeeId.value)
  } catch (err) {
    if (axios.isAxiosError(err) && err.response?.status === 404) {
      notFound.value = true
    } else {
      error.value =
        err instanceof Error ? err.message : 'No se pudo cargar el detalle'
    }
  } finally {
    loading.value = false
  }
}

function openCreate() {
  actionError.value = null
  formState.value = { open: true, benefit: null }
}

function openEdit(benefit: Benefit) {
  actionError.value = null
  formState.value = { open: true, benefit }
}

function closeForm() {
  formState.value = { open: false }
}

function onSaved(benefit: Benefit, mode: 'create' | 'update') {
  if (!data.value) return
  if (mode === 'create') {
    data.value.benefits = [benefit, ...data.value.benefits]
  } else {
    data.value.benefits = data.value.benefits.map((b) =>
      b.id === benefit.id ? benefit : b,
    )
  }
  closeForm()
}

async function openEditEmployee() {
  if (editEmployeeLoading.value) return
  actionError.value = null
  editEmployeeLoading.value = true
  try {
    editingEmployee.value = await employeesService.find(employeeId.value)
  } catch (err) {
    actionError.value =
      err instanceof Error ? err.message : 'No se pudo cargar el empleado para editar'
  } finally {
    editEmployeeLoading.value = false
  }
}

function closeEditEmployee() {
  editingEmployee.value = null
}

async function onEmployeeSaved() {
  editingEmployee.value = null
  // Recargamos para que la vista refleje cualquier cambio (incluida la geocodificación
  // de Nominatim si cambió la ciudad).
  await load()
}

function openDelete(benefit: Benefit) {
  actionError.value = null
  deletingBenefit.value = benefit
}

function cancelDelete() {
  if (deleteLoading.value) return
  deletingBenefit.value = null
}

async function confirmDelete() {
  if (!deletingBenefit.value || deleteLoading.value) return
  deleteLoading.value = true
  const idToRemove = deletingBenefit.value.id
  try {
    await benefitsService.remove(idToRemove)
    if (data.value) {
      data.value.benefits = data.value.benefits.filter((b) => b.id !== idToRemove)
    }
    deletingBenefit.value = null
  } catch (err) {
    actionError.value =
      err instanceof Error ? err.message : 'No se pudo eliminar el beneficio'
    deletingBenefit.value = null
    await load()
  } finally {
    deleteLoading.value = false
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

function formatDate(iso: string): string {
  return new Date(iso).toLocaleDateString('es-CO', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
  })
}

onMounted(load)
watch(employeeId, load)
</script>

<template>
  <section class="mx-auto max-w-5xl px-6 py-10">
    <RouterLink
      to="/employees"
      class="mb-6 inline-flex items-center gap-2 text-sm font-medium text-slate-500 transition hover:text-slate-900"
    >
      <svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
        <path d="m15 18-6-6 6-6" stroke-linecap="round" stroke-linejoin="round" />
      </svg>
      Volver a empleados
    </RouterLink>

    <StateMessage
      v-if="loading"
      variant="loading"
      title="Cargando detalle del empleado…"
    />

    <StateMessage
      v-else-if="notFound"
      variant="error"
      title="Empleado no encontrado"
      :description="`No existe un empleado con id ${employeeId} en el servicio de empleados.`"
    />

    <StateMessage
      v-else-if="error"
      variant="error"
      title="No pudimos cargar el detalle"
      :description="error"
    />

    <div v-else-if="data" class="space-y-6">
      <!-- Tarjeta principal del empleado -->
      <article class="overflow-hidden rounded-xl border border-slate-200 bg-white shadow-sm">
        <div class="flex flex-wrap items-start justify-between gap-6 px-6 py-6">
          <div class="flex items-center gap-4">
            <div
              class="flex h-14 w-14 items-center justify-center rounded-full bg-indigo-100 text-base font-semibold text-indigo-700"
            >
              {{ initials(data.employee.nombre) }}
            </div>
            <div>
              <h1 class="text-2xl font-semibold tracking-tight text-slate-900">
                {{ data.employee.nombre }}
              </h1>
              <p class="mt-1 text-sm text-slate-500">
                {{ data.employee.cargo }} · ID #{{ data.employee.id }}
              </p>
            </div>
          </div>

          <div class="flex items-center gap-2">
            <button
              type="button"
              @click="load"
              :disabled="loading"
              class="inline-flex items-center gap-2 rounded-lg border border-slate-200 bg-white px-3 py-2 text-sm font-medium text-slate-700 shadow-sm transition hover:bg-slate-50 disabled:opacity-50"
            >
              <svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M21 12a9 9 0 1 1-3-6.7" stroke-linecap="round" />
                <path d="M21 4v5h-5" stroke-linecap="round" stroke-linejoin="round" />
              </svg>
              Recargar
            </button>

            <button
              type="button"
              @click="openEditEmployee"
              :disabled="editEmployeeLoading"
              aria-label="Editar empleado"
              title="Editar empleado"
              class="inline-flex h-9 w-9 items-center justify-center rounded-lg border border-slate-200 bg-white text-slate-700 shadow-sm transition hover:bg-slate-50 disabled:opacity-50"
            >
              <svg
                v-if="editEmployeeLoading"
                class="h-4 w-4 animate-spin"
                viewBox="0 0 24 24"
                fill="none"
              >
                <circle cx="12" cy="12" r="10" stroke="currentColor" stroke-width="3" opacity="0.25" />
                <path d="M22 12a10 10 0 0 1-10 10" stroke="currentColor" stroke-width="3" stroke-linecap="round" />
              </svg>
              <svg v-else class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M12 20h9" stroke-linecap="round" stroke-linejoin="round" />
                <path
                  d="M16.5 3.5a2.121 2.121 0 0 1 3 3L7 19l-4 1 1-4 12.5-12.5Z"
                  stroke-linecap="round"
                  stroke-linejoin="round"
                />
              </svg>
            </button>
          </div>
        </div>

        <div class="grid gap-px bg-slate-100 sm:grid-cols-3">
          <div class="bg-white px-6 py-4">
            <p class="text-xs font-medium uppercase tracking-wide text-slate-500">Ciudad</p>
            <p class="mt-1 text-sm font-medium text-slate-900">{{ data.employee.ciudad }}</p>
          </div>
          <div class="bg-white px-6 py-4 sm:col-span-2">
            <p class="text-xs font-medium uppercase tracking-wide text-slate-500">Ubicación</p>
            <template v-if="data.employee.location">
              <p class="mt-1 text-sm text-slate-700 line-clamp-1" :title="data.employee.location.display_name">
                {{ data.employee.location.display_name }}
              </p>
              <a
                v-if="osmUrl"
                :href="osmUrl"
                target="_blank"
                rel="noopener"
                class="mt-1 inline-flex items-center gap-1 text-xs font-medium text-indigo-600 hover:text-indigo-700"
              >
                Ver en OpenStreetMap
                <svg class="h-3 w-3" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                  <path d="M7 17 17 7M9 7h8v8" stroke-linecap="round" stroke-linejoin="round" />
                </svg>
              </a>
            </template>
            <p v-else class="mt-1 text-sm italic text-slate-400">
              Sin coordenadas (Nominatim no respondió o la ciudad no fue encontrada)
            </p>
          </div>
        </div>
      </article>

      <!-- Sección de beneficios -->
      <article class="overflow-hidden rounded-xl border border-slate-200 bg-white shadow-sm">
        <header class="flex flex-wrap items-center justify-between gap-3 border-b border-slate-100 px-6 py-4">
          <div>
            <h2 class="text-base font-semibold text-slate-900">Beneficios</h2>
            <p class="text-xs text-slate-500">
              {{ data.benefits.length }} beneficio{{ data.benefits.length === 1 ? '' : 's' }} activo{{ data.benefits.length === 1 ? '' : 's' }}
            </p>
          </div>

          <div class="flex items-center gap-4">
            <div class="text-right">
              <p class="text-xs font-medium uppercase tracking-wide text-slate-500">Total</p>
              <p class="text-lg font-semibold tabular-nums text-slate-900">
                {{ formatCurrency(totalBenefits) }}
              </p>
            </div>

            <button
              type="button"
              @click="openCreate"
              class="inline-flex items-center gap-2 rounded-lg bg-indigo-600 px-3 py-2 text-sm font-semibold text-white shadow-sm transition hover:bg-indigo-700"
            >
              <svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M12 5v14M5 12h14" stroke-linecap="round" />
              </svg>
              Nuevo beneficio
            </button>
          </div>
        </header>

        <p
          v-if="actionError"
          class="border-b border-red-100 bg-red-50 px-6 py-2 text-sm text-red-700"
        >
          {{ actionError }}
        </p>

        <StateMessage
          v-if="data.benefits.length === 0"
          variant="empty"
          title="Este empleado aún no tiene beneficios"
          description="Cuando se asignen aparecerán aquí."
        />

        <div v-else class="overflow-x-auto">
          <table class="min-w-full divide-y divide-slate-100 text-sm">
            <thead class="bg-slate-50">
              <tr class="text-left text-xs font-medium uppercase tracking-wide text-slate-500">
                <th class="px-6 py-3">Beneficio</th>
                <th class="px-6 py-3">Creado</th>
                <th class="px-6 py-3 text-right">Valor</th>
                <th class="px-6 py-3 text-right">Acciones</th>
              </tr>
            </thead>
            <tbody class="divide-y divide-slate-100">
              <tr v-for="benefit in data.benefits" :key="benefit.id" class="hover:bg-slate-50">
                <td class="px-6 py-3">
                  <p class="font-medium text-slate-900">{{ benefit.name }}</p>
                  <p class="text-xs text-slate-500">ID #{{ benefit.id }}</p>
                </td>
                <td class="px-6 py-3 text-slate-700">{{ formatDate(benefit.created_at) }}</td>
                <td class="px-6 py-3 text-right font-medium tabular-nums text-slate-900">
                  {{ formatCurrency(benefit.value) }}
                </td>
                <td class="px-6 py-3 text-right">
                  <div class="flex items-center justify-end gap-1">
                    <button
                      type="button"
                      @click="openEdit(benefit)"
                      :aria-label="`Editar ${benefit.name}`"
                      title="Editar"
                      class="inline-flex h-8 w-8 items-center justify-center rounded-md text-slate-500 transition hover:bg-indigo-50 hover:text-indigo-600"
                    >
                      <svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                        <path d="M12 20h9" stroke-linecap="round" stroke-linejoin="round" />
                        <path
                          d="M16.5 3.5a2.121 2.121 0 0 1 3 3L7 19l-4 1 1-4 12.5-12.5Z"
                          stroke-linecap="round"
                          stroke-linejoin="round"
                        />
                      </svg>
                    </button>
                    <button
                      type="button"
                      @click="openDelete(benefit)"
                      :aria-label="`Eliminar ${benefit.name}`"
                      title="Eliminar"
                      class="inline-flex h-8 w-8 items-center justify-center rounded-md text-slate-500 transition hover:bg-red-50 hover:text-red-600"
                    >
                      <svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                        <path d="M3 6h18" stroke-linecap="round" />
                        <path
                          d="M8 6V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2m3 0v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6h14Z"
                          stroke-linecap="round"
                          stroke-linejoin="round"
                        />
                        <path d="M10 11v6M14 11v6" stroke-linecap="round" />
                      </svg>
                    </button>
                  </div>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </article>
    </div>

    <BenefitFormModal
      v-if="formState.open && data"
      :employee-id="data.employee.id"
      :employee-name="data.employee.nombre"
      :benefit="formState.benefit ?? undefined"
      @close="closeForm"
      @saved="onSaved"
    />

    <ConfirmDialog
      v-if="deletingBenefit"
      title="Eliminar beneficio"
      :message="`Se eliminará el beneficio “${deletingBenefit.name}”. Esta acción no se puede deshacer desde la UI.`"
      confirm-label="Eliminar"
      destructive
      :loading="deleteLoading"
      @confirm="confirmDelete"
      @cancel="cancelDelete"
    />

    <EmployeeFormModal
      v-if="editingEmployee"
      :employee="editingEmployee"
      @close="closeEditEmployee"
      @saved="onEmployeeSaved"
    />
  </section>
</template>

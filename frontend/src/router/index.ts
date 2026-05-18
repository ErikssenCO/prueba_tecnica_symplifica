import { createRouter, createWebHistory, type RouteRecordRaw } from 'vue-router'
import { useAuth } from '../composables/useAuth'

const routes: RouteRecordRaw[] = [
  { path: '/', redirect: '/employees' },
  {
    path: '/login',
    name: 'login',
    component: () => import('../views/LoginView.vue'),
    meta: { title: 'Iniciar sesión', public: true },
  },
  {
    path: '/employees',
    name: 'employees',
    component: () => import('../views/EmployeesListView.vue'),
    meta: { title: 'Empleados' },
  },
  {
    path: '/employees/:id',
    name: 'employee-detail',
    component: () => import('../views/EmployeeDetailView.vue'),
    meta: { title: 'Detalle del empleado' },
    props: true,
  },
]

export const router = createRouter({
  history: createWebHistory(),
  routes,
})

router.beforeEach((to) => {
  const { token, isAuthenticated, clearSession } = useAuth()
  const isPublic = to.meta.public === true

  // Si hay token pero ya expiró, lo limpiamos antes de decidir la ruta para
  // que el header y el resto de la app reflejen la sesión cerrada de inmediato.
  if (token.value && !isAuthenticated.value) {
    clearSession()
  }

  if (!isPublic && !isAuthenticated.value) {
    return { name: 'login', query: { redirect: to.fullPath } }
  }

  if (isPublic && isAuthenticated.value && to.name === 'login') {
    return { path: '/employees' }
  }
})

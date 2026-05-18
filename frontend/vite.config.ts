import { defineConfig, loadEnv } from 'vite'
import vue from '@vitejs/plugin-vue'
import tailwindcss from '@tailwindcss/vite'

// https://vite.dev/config/
export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), '')
  const employeesTarget = env.VITE_EMPLOYEES_API_URL ?? 'http://localhost:8090'
  const benefitsTarget = env.VITE_BENEFITS_API_URL ?? 'http://localhost:3000'

  return {
    plugins: [vue(), tailwindcss()],
    server: {
      port: 5173,
      proxy: {
        '/api/employees': {
          target: employeesTarget,
          changeOrigin: true,
        },
        '/api/v1': {
          target: benefitsTarget,
          changeOrigin: true,
        },
      },
    },
  }
})

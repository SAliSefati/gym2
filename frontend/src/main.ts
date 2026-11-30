import { createPinia } from 'pinia'
import { createApp } from 'vue'

import App from '@/App.vue'
import router from '@/router'
import { useAuthStore } from '@/stores/auth'
import '@/assets/main.css'

async function start(): Promise<void> {
  const app = createApp(App)
  const pinia = createPinia()

  app.use(pinia)

  // Restore the session from the httpOnly refresh cookie *before* the router is
  // installed. `app.use(router)` starts the first navigation immediately, and the
  // guards must already see the real authentication state; otherwise a reload of
  // a protected route is redirected to /login even though the refresh succeeds.
  // Nothing is mounted yet, so there is no flash of the login page.
  await useAuthStore(pinia).bootstrap()

  app.use(router)
  await router.isReady()
  app.mount('#app')
}

void start()

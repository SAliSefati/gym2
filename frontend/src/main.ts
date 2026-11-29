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
  app.use(router)

  // Try to restore the session from the httpOnly refresh cookie before the
  // first navigation, so guards see the real authentication state.
  await useAuthStore(pinia).bootstrap()

  await router.isReady()
  app.mount('#app')
}

void start()

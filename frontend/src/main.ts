import { createApp } from 'vue'
import '@fontsource-variable/golos-text'
import '@fontsource-variable/unbounded'
import './style.css'
import App from './App.vue'
import { createPinia } from 'pinia'
import { router } from './router';
const pinia = createPinia()

createApp(App).use(pinia).use(router).mount('#app')

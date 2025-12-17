import { createRouter, createWebHistory } from 'vue-router'

import { IndexPage } from './pages'
import { RoomPage } from './pages'

const routes = [
  { path: '/', component: IndexPage },
  { path: '/room/:id', component: RoomPage },
]

export const router = createRouter({
  history: createWebHistory(),
  routes,
})
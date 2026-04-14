import { createRouter, createWebHistory } from 'vue-router'
import { useAuthStore } from '@/stores/auth'

const routes = [
  // ─── Public ────────────────────────────────────────────
  {
    path: '/',
    name: 'Home',
    component: () => import('@/views/HomePage.vue'),
  },
  {
    path: '/events',
    name: 'EventList',
    component: () => import('@/views/EventListPage.vue'),
  },
  {
    path: '/events/:slug',
    name: 'EventDetail',
    component: () => import('@/views/EventDetailPage.vue'),
    props: true,
  },

  // ─── Auth ──────────────────────────────────────────────
  {
    path: '/login',
    name: 'Login',
    component: () => import('@/views/LoginPage.vue'),
    meta: { guest: true },
  },
  {
    path: '/signup',
    name: 'Signup',
    component: () => import('@/views/SignupPage.vue'),
    meta: { guest: true },
  },

  // ─── Attendee ──────────────────────────────────────────
  {
    path: '/my-tickets',
    name: 'MyTickets',
    component: () => import('@/views/MyTicketsPage.vue'),
    meta: { requiresAuth: true },
  },

  // ─── Organizer ─────────────────────────────────────────
  {
    path: '/organizer/events',
    name: 'OrganizerEvents',
    component: () => import('@/views/organizer/MyEventsPage.vue'),
    meta: { requiresAuth: true, roles: ['ORGANIZER', 'ADMIN'] },
  },
  {
    path: '/organizer/events/create',
    name: 'CreateEvent',
    component: () => import('@/views/organizer/CreateEventPage.vue'),
    meta: { requiresAuth: true, roles: ['ORGANIZER', 'ADMIN'] },
  },
  {
    path: '/organizer/events/:id/edit',
    name: 'EditEvent',
    component: () => import('@/views/organizer/EditEventPage.vue'),
    meta: { requiresAuth: true, roles: ['ORGANIZER', 'ADMIN'] },
    props: true,
  },
  {
    path: '/organizer/events/:id/attendees',
    name: 'EventAttendees',
    component: () => import('@/views/organizer/EventAttendeesPage.vue'),
    meta: { requiresAuth: true, roles: ['ORGANIZER', 'ADMIN'] },
    props: true,
  },

  // ─── Admin ─────────────────────────────────────────────
  {
    path: '/admin/dashboard',
    name: 'AdminDashboard',
    component: () => import('@/views/admin/AdminDashboard.vue'),
    meta: { requiresAuth: true, roles: ['ADMIN'] },
  },
  {
    path: '/admin/events/pending',
    name: 'AdminPendingEvents',
    component: () => import('@/views/admin/PendingEventsPage.vue'),
    meta: { requiresAuth: true, roles: ['ADMIN'] },
  },
  {
    path: '/admin/users',
    name: 'AdminUsers',
    component: () => import('@/views/admin/UsersPage.vue'),
    meta: { requiresAuth: true, roles: ['ADMIN'] },
  },

  // ─── Catch-all ─────────────────────────────────────────
  {
    path: '/:pathMatch(.*)*',
    name: 'NotFound',
    component: () => import('@/views/NotFoundPage.vue'),
  },
]

const router = createRouter({
  history: createWebHistory(),
  routes,
  scrollBehavior() {
    return { top: 0 }
  },
})

// Navigation guards
router.beforeEach((to) => {
  const auth = useAuthStore()

  if (to.meta.requiresAuth && !auth.isAuthenticated) {
    return { name: 'Login', query: { redirect: to.fullPath } }
  }

  if (to.meta.guest && auth.isAuthenticated) {
    return { name: 'Home' }
  }

  if (to.meta.roles && !to.meta.roles.includes(auth.user?.role)) {
    return { name: 'Home' }
  }
})

export default router

<script setup>
import { ref } from 'vue'
import { RouterLink } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useRouter } from 'vue-router'

const auth = useAuthStore()
const router = useRouter()
const mobileMenuOpen = ref(false)

function handleLogout() {
  auth.logout()
  router.push({ name: 'Home' })
  mobileMenuOpen.value = false
}
</script>

<template>
  <nav class="bg-white border-b border-gray-200 sticky top-0 z-50">
    <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
      <div class="flex justify-between h-16">
        <!-- Logo -->
        <div class="flex items-center">
          <RouterLink to="/" class="flex items-center gap-2">
            <span class="text-2xl">🎫</span>
            <span class="font-display font-bold text-xl text-primary-700">EventNest</span>
          </RouterLink>
          <!-- Desktop Nav -->
          <div class="hidden md:flex ml-10 gap-6">
            <RouterLink to="/events" class="text-sm font-medium text-gray-600 hover:text-primary-600 transition-colors">
              Browse Events
            </RouterLink>
            <RouterLink
              v-if="auth.isOrganizer"
              to="/organizer/events"
              class="text-sm font-medium text-gray-600 hover:text-primary-600 transition-colors"
            >
              My Events
            </RouterLink>
            <RouterLink
              v-if="auth.isAdmin"
              to="/admin/dashboard"
              class="text-sm font-medium text-gray-600 hover:text-primary-600 transition-colors"
            >
              Admin
            </RouterLink>
          </div>
        </div>

        <!-- Right side -->
        <div class="hidden md:flex items-center gap-4">
          <template v-if="auth.isAuthenticated">
            <RouterLink to="/my-tickets" class="text-sm font-medium text-gray-600 hover:text-primary-600">
              My Tickets
            </RouterLink>
            <RouterLink
              v-if="auth.isOrganizer"
              to="/organizer/events/create"
              class="btn-accent text-sm"
            >
              + Create Event
            </RouterLink>
            <div class="flex items-center gap-3 ml-2">
              <div class="w-8 h-8 rounded-full bg-primary-100 text-primary-700 flex items-center justify-center text-sm font-semibold">
                {{ auth.user?.first_name?.[0] }}{{ auth.user?.last_name?.[0] }}
              </div>
              <button @click="handleLogout" class="text-sm text-gray-500 hover:text-red-600">
                Logout
              </button>
            </div>
          </template>
          <template v-else>
            <RouterLink to="/login" class="btn-secondary text-sm">Log in</RouterLink>
            <RouterLink to="/signup" class="btn-primary text-sm">Sign up</RouterLink>
          </template>
        </div>

        <!-- Mobile hamburger -->
        <button
          class="md:hidden flex items-center"
          @click="mobileMenuOpen = !mobileMenuOpen"
          aria-label="Toggle menu"
        >
          <svg class="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path
              v-if="!mobileMenuOpen"
              stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
              d="M4 6h16M4 12h16M4 18h16"
            />
            <path
              v-else
              stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
              d="M6 18L18 6M6 6l12 12"
            />
          </svg>
        </button>
      </div>
    </div>

    <!-- Mobile menu -->
    <div v-if="mobileMenuOpen" class="md:hidden border-t border-gray-100 bg-white px-4 py-4 space-y-3">
      <RouterLink to="/events" class="block text-sm font-medium text-gray-700" @click="mobileMenuOpen = false">Browse Events</RouterLink>
      <template v-if="auth.isAuthenticated">
        <RouterLink to="/my-tickets" class="block text-sm text-gray-700" @click="mobileMenuOpen = false">My Tickets</RouterLink>
        <RouterLink v-if="auth.isOrganizer" to="/organizer/events" class="block text-sm text-gray-700" @click="mobileMenuOpen = false">My Events</RouterLink>
        <RouterLink v-if="auth.isAdmin" to="/admin/dashboard" class="block text-sm text-gray-700" @click="mobileMenuOpen = false">Admin</RouterLink>
        <button @click="handleLogout" class="block text-sm text-red-600">Logout</button>
      </template>
      <template v-else>
        <RouterLink to="/login" class="block text-sm text-gray-700" @click="mobileMenuOpen = false">Log in</RouterLink>
        <RouterLink to="/signup" class="block text-sm font-medium text-primary-600" @click="mobileMenuOpen = false">Sign up</RouterLink>
      </template>
    </div>
  </nav>
</template>

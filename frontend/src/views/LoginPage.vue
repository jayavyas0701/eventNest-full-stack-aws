<script setup>
import { ref } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import { useAuthStore } from '@/stores/auth'

const auth = useAuthStore()
const router = useRouter()
const route = useRoute()

const email = ref('')
const password = ref('')

async function handleLogin() {
  try {
    await auth.login(email.value, password.value)
    const redirect = route.query.redirect || '/'
    router.push(redirect)
  } catch {
    // error is set in store
  }
}
</script>

<template>
  <div class="min-h-[80vh] flex items-center justify-center px-4">
    <div class="w-full max-w-md">
      <div class="text-center mb-8">
        <h1 class="font-display text-3xl font-bold">Welcome back</h1>
        <p class="text-gray-500 mt-2">Log in to your EventNest account</p>
      </div>

      <div class="bg-white rounded-xl border border-gray-200 p-8">
        <div class="space-y-4">
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-1">Email</label>
            <input v-model="email" type="email" class="input-field" placeholder="you@example.com" @keyup.enter="handleLogin" />
          </div>
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-1">Password</label>
            <input v-model="password" type="password" class="input-field" placeholder="••••••••" @keyup.enter="handleLogin" />
          </div>

          <p v-if="auth.error" class="text-sm text-red-600">{{ auth.error }}</p>

          <button @click="handleLogin" :disabled="auth.loading" class="btn-primary w-full py-3">
            {{ auth.loading ? 'Logging in...' : 'Log in' }}
          </button>
        </div>

        <p class="text-center text-sm text-gray-500 mt-6">
          Don't have an account?
          <RouterLink to="/signup" class="text-primary-600 font-medium hover:underline">Sign up</RouterLink>
        </p>

        <!-- Dev helper -->
        <div class="mt-6 p-3 bg-gray-50 rounded-lg text-xs text-gray-500">
          <p class="font-medium mb-1">Test accounts (password: password123):</p>
          <p>Admin: admin@eventnest.com</p>
          <p>Organizer: organizer1@eventnest.com</p>
          <p>Attendee: attendee1@eventnest.com</p>
        </div>
      </div>
    </div>
  </div>
</template>

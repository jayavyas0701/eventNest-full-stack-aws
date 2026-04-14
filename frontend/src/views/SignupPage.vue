<script setup>
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'

const auth = useAuthStore()
const router = useRouter()

const form = ref({ first_name: '', last_name: '', email: '', password: '', role: 'ATTENDEE' })
const confirmPassword = ref('')
const localError = ref('')

async function handleSignup() {
  localError.value = ''
  if (form.value.password !== confirmPassword.value) {
    localError.value = 'Passwords do not match'
    return
  }
  try {
    await auth.signup(form.value)
    router.push({ name: 'Login', query: { registered: 'true' } })
  } catch {
    // error handled in store
  }
}
</script>

<template>
  <div class="min-h-[80vh] flex items-center justify-center px-4 py-8">
    <div class="w-full max-w-md">
      <div class="text-center mb-8">
        <h1 class="font-display text-3xl font-bold">Create your account</h1>
        <p class="text-gray-500 mt-2">Join EventNest to discover and create events</p>
      </div>

      <div class="bg-white rounded-xl border border-gray-200 p-8">
        <div class="space-y-4">
          <div class="grid grid-cols-2 gap-3">
            <div>
              <label class="block text-sm font-medium text-gray-700 mb-1">First Name</label>
              <input v-model="form.first_name" type="text" class="input-field" placeholder="Alice" />
            </div>
            <div>
              <label class="block text-sm font-medium text-gray-700 mb-1">Last Name</label>
              <input v-model="form.last_name" type="text" class="input-field" placeholder="Johnson" />
            </div>
          </div>
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-1">Email</label>
            <input v-model="form.email" type="email" class="input-field" placeholder="you@example.com" />
          </div>
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-1">Password</label>
            <input v-model="form.password" type="password" class="input-field" placeholder="Min 8 characters" />
          </div>
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-1">Confirm Password</label>
            <input v-model="confirmPassword" type="password" class="input-field" placeholder="••••••••" @keyup.enter="handleSignup" />
          </div>
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-1">I want to</label>
            <select v-model="form.role" class="input-field">
              <option value="ATTENDEE">Attend events</option>
              <option value="ORGANIZER">Organize events</option>
            </select>
          </div>

          <p v-if="localError || auth.error" class="text-sm text-red-600">{{ localError || auth.error }}</p>

          <button @click="handleSignup" :disabled="auth.loading" class="btn-primary w-full py-3">
            {{ auth.loading ? 'Creating account...' : 'Sign up' }}
          </button>
        </div>

        <p class="text-center text-sm text-gray-500 mt-6">
          Already have an account?
          <RouterLink to="/login" class="text-primary-600 font-medium hover:underline">Log in</RouterLink>
        </p>
      </div>
    </div>
  </div>
</template>

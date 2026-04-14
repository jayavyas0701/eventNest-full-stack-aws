import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import api from '@/services/api'

export const useAuthStore = defineStore('auth', () => {
  // State
  const user = ref(JSON.parse(localStorage.getItem('user') || 'null'))
  const accessToken = ref(localStorage.getItem('access_token') || '')
  const refreshToken = ref(localStorage.getItem('refresh_token') || '')
  const loading = ref(false)
  const error = ref('')

  // Getters
  const isAuthenticated = computed(() => !!accessToken.value)
  const isOrganizer = computed(() => ['ORGANIZER', 'ADMIN'].includes(user.value?.role))
  const isAdmin = computed(() => user.value?.role === 'ADMIN')
  const fullName = computed(() =>
    user.value ? `${user.value.first_name} ${user.value.last_name}` : ''
  )

  // Actions
  function setAccessToken(token) {
    accessToken.value = token
    localStorage.setItem('access_token', token)
  }

  async function login(email, password) {
    loading.value = true
    error.value = ''
    try {
      const { data } = await api.post('/auth/login', { email, password })
      user.value = data.user
      accessToken.value = data.access_token
      refreshToken.value = data.refresh_token
      localStorage.setItem('user', JSON.stringify(data.user))
      localStorage.setItem('access_token', data.access_token)
      localStorage.setItem('refresh_token', data.refresh_token)
      return data.user
    } catch (err) {
      error.value = err.response?.data?.message || 'Login failed'
      throw err
    } finally {
      loading.value = false
    }
  }

  async function signup(formData) {
    loading.value = true
    error.value = ''
    try {
      const { data } = await api.post('/auth/signup', formData)
      return data
    } catch (err) {
      error.value = err.response?.data?.message || err.response?.data?.details || 'Signup failed'
      throw err
    } finally {
      loading.value = false
    }
  }

  function logout() {
    user.value = null
    accessToken.value = ''
    refreshToken.value = ''
    localStorage.removeItem('user')
    localStorage.removeItem('access_token')
    localStorage.removeItem('refresh_token')
  }

  async function fetchProfile() {
    try {
      const { data } = await api.get('/auth/me')
      user.value = data
      localStorage.setItem('user', JSON.stringify(data))
    } catch {
      logout()
    }
  }

  return {
    user, accessToken, refreshToken, loading, error,
    isAuthenticated, isOrganizer, isAdmin, fullName,
    setAccessToken, login, signup, logout, fetchProfile,
  }
})

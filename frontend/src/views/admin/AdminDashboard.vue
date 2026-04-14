<script setup>
import { ref, onMounted } from 'vue'
import api from '@/services/api'

const stats = ref({ pendingEvents: 0, totalUsers: 0 })
const loading = ref(true)

onMounted(async () => {
  try {
    const [eventsRes, usersRes] = await Promise.all([
      api.get('/admin/events/pending'),
      api.get('/admin/users?per_page=1'),
    ])
    stats.value.pendingEvents = eventsRes.data.total
    stats.value.totalUsers = usersRes.data.total
  } finally {
    loading.value = false
  }
})
</script>

<template>
  <div class="max-w-5xl mx-auto px-4 py-8">
    <h1 class="font-display text-3xl font-bold mb-6">Admin Dashboard</h1>
    <div v-if="loading" class="text-center py-16 text-gray-400">Loading...</div>
    <template v-else>
      <div class="grid grid-cols-1 sm:grid-cols-3 gap-4 mb-8">
        <div class="card p-6 text-center">
          <p class="text-3xl font-bold text-yellow-600">{{ stats.pendingEvents }}</p>
          <p class="text-sm text-gray-500 mt-1">Pending Events</p>
        </div>
        <div class="card p-6 text-center">
          <p class="text-3xl font-bold text-primary-600">{{ stats.totalUsers }}</p>
          <p class="text-sm text-gray-500 mt-1">Total Users</p>
        </div>
        <div class="card p-6 text-center">
          <p class="text-3xl font-bold text-green-600">✓</p>
          <p class="text-sm text-gray-500 mt-1">System Healthy</p>
        </div>
      </div>
      <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
        <RouterLink to="/admin/events/pending" class="card p-6 hover:border-primary-300">
          <h3 class="font-semibold mb-1">Review Pending Events</h3>
          <p class="text-sm text-gray-500">Approve or reject events submitted by organizers.</p>
        </RouterLink>
        <RouterLink to="/admin/users" class="card p-6 hover:border-primary-300">
          <h3 class="font-semibold mb-1">Manage Users</h3>
          <p class="text-sm text-gray-500">View all users, deactivate accounts if needed.</p>
        </RouterLink>
      </div>
    </template>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import api from '@/services/api'
import dayjs from 'dayjs'

const users = ref([])
const loading = ref(true)

onMounted(async () => {
  try {
    const { data } = await api.get('/admin/users')
    users.value = data.users
  } finally {
    loading.value = false
  }
})

async function deactivate(userId) {
  if (!confirm('Deactivate this user?')) return
  await api.post(`/admin/users/${userId}/deactivate`)
  users.value = users.value.map(u => u.id === userId ? { ...u, is_active: false } : u)
}

const roleBadge = (r) => ({ ADMIN: 'badge-red', ORGANIZER: 'badge-blue', ATTENDEE: 'badge-green' }[r] || 'badge')
</script>

<template>
  <div class="max-w-5xl mx-auto px-4 py-8">
    <RouterLink to="/admin/dashboard" class="text-sm text-gray-500 hover:text-primary-600 mb-4 inline-block">← Dashboard</RouterLink>
    <h1 class="font-display text-3xl font-bold mb-6">Users</h1>
    <div v-if="loading" class="text-center py-16 text-gray-400">Loading...</div>
    <div v-else class="overflow-x-auto">
      <table class="w-full text-sm">
        <thead><tr class="border-b text-left text-gray-500">
          <th class="py-3 font-medium">Name</th><th class="py-3 font-medium">Email</th>
          <th class="py-3 font-medium">Role</th><th class="py-3 font-medium">Status</th>
          <th class="py-3 font-medium">Joined</th><th class="py-3 font-medium">Actions</th>
        </tr></thead>
        <tbody>
          <tr v-for="u in users" :key="u.id" class="border-b">
            <td class="py-3">{{ u.first_name }} {{ u.last_name }}</td>
            <td class="py-3 text-gray-600">{{ u.email }}</td>
            <td class="py-3"><span :class="roleBadge(u.role)">{{ u.role }}</span></td>
            <td class="py-3"><span :class="u.is_active ? 'badge-green' : 'badge-red'">{{ u.is_active ? 'Active' : 'Inactive' }}</span></td>
            <td class="py-3 text-gray-500">{{ dayjs(u.created_at).format('MMM D, YYYY') }}</td>
            <td class="py-3">
              <button v-if="u.is_active && u.role !== 'ADMIN'" @click="deactivate(u.id)" class="text-xs text-red-600 hover:underline">Deactivate</button>
            </td>
          </tr>
        </tbody>
      </table>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import api from '@/services/api'
import dayjs from 'dayjs'

const events = ref([])
const loading = ref(true)
const actionError = ref('')
const rejectionReasons = ref({})

onMounted(async () => {
  try {
    const { data } = await api.get('/admin/events/pending')
    events.value = data.events
  } finally {
    loading.value = false
  }
})

async function approve(id) {
  actionError.value = ''
  try {
    await api.post(`/admin/events/${id}/approve`)
    events.value = events.value.filter(e => e.id !== id)
  } catch (err) {
    actionError.value = err.response?.data?.message || 'Could not approve event'
  }
}

async function reject(id) {
  actionError.value = ''
  try {
    await api.post(`/admin/events/${id}/reject`, { reason: rejectionReasons.value[id] || 'No reason provided' })
    events.value = events.value.filter(e => e.id !== id)
  } catch (err) {
    actionError.value = err.response?.data?.message || 'Could not reject event'
  }
}
</script>

<template>
  <div class="max-w-5xl mx-auto px-4 py-8">
    <RouterLink to="/admin/dashboard" class="text-sm text-gray-500 hover:text-primary-600 mb-4 inline-block">← Dashboard</RouterLink>
    <h1 class="font-display text-3xl font-bold mb-6">Pending Events</h1>
    <p v-if="actionError" class="mb-4 rounded-lg border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">{{ actionError }}</p>
    <div v-if="loading" class="text-center py-16 text-gray-400">Loading...</div>
    <div v-else-if="events.length === 0" class="text-center py-16 text-gray-400">
      <p class="text-lg">No events pending review 🎉</p>
    </div>
    <div v-else class="space-y-4">
      <div v-for="event in events" :key="event.id" class="card p-5">
        <div class="flex flex-col lg:flex-row justify-between gap-4">
          <div class="flex-1">
            <h3 class="font-semibold text-gray-900 text-lg">{{ event.title }}</h3>
            <p class="text-sm text-gray-500 mt-1">
              By {{ event.organizer.first_name }} {{ event.organizer.last_name }} ({{ event.organizer.email }})
            </p>
            <p class="text-sm text-gray-500">{{ dayjs(event.start_date).format('MMM D, YYYY · h:mm A') }}</p>
            <span v-if="event.category" class="badge-blue mt-2 inline-block">{{ event.category.name }}</span>
          </div>
          <div class="w-full lg:w-72 space-y-2">
            <textarea
              v-model="rejectionReasons[event.id]"
              class="input-field min-h-[72px] text-sm"
              maxlength="500"
              placeholder="Optional rejection reason"
            />
            <div class="flex items-start gap-2">
              <button @click="approve(event.id)" class="btn bg-green-600 text-white hover:bg-green-700 text-sm flex-1">Approve</button>
              <button @click="reject(event.id)" class="btn-danger text-sm flex-1">Reject</button>
            </div>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

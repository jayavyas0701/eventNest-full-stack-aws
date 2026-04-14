<script setup>
import { ref, onMounted } from 'vue'
import api from '@/services/api'
import dayjs from 'dayjs'

const props = defineProps({ id: String })
const attendees = ref([])
const loading = ref(true)

onMounted(async () => {
  try {
    const { data } = await api.get(`/events/${props.id}/attendees`)
    attendees.value = data.attendees
  } finally {
    loading.value = false
  }
})
</script>

<template>
  <div class="max-w-4xl mx-auto px-4 py-8">
    <RouterLink to="/organizer/events" class="text-sm text-gray-500 hover:text-primary-600 mb-4 inline-block">← Back to My Events</RouterLink>
    <h1 class="font-display text-3xl font-bold mb-6">Attendee List</h1>
    <div v-if="loading" class="text-center py-16 text-gray-400">Loading...</div>
    <div v-else-if="attendees.length === 0" class="text-center py-16 text-gray-400">No registrations yet.</div>
    <div v-else class="overflow-x-auto">
      <table class="w-full text-sm">
        <thead><tr class="border-b text-left text-gray-500">
          <th class="py-3 font-medium">Name</th><th class="py-3 font-medium">Email</th>
          <th class="py-3 font-medium">Tickets</th><th class="py-3 font-medium">Status</th>
          <th class="py-3 font-medium">Registered</th>
        </tr></thead>
        <tbody>
          <tr v-for="a in attendees" :key="a.registration_id" class="border-b">
            <td class="py-3">{{ a.first_name }} {{ a.last_name }}</td>
            <td class="py-3 text-gray-600">{{ a.email }}</td>
            <td class="py-3">{{ a.ticket_count }}</td>
            <td class="py-3"><span :class="a.status === 'CONFIRMED' ? 'badge-green' : 'badge-red'">{{ a.status }}</span></td>
            <td class="py-3 text-gray-500">{{ dayjs(a.registered_at).format('MMM D, YYYY') }}</td>
          </tr>
        </tbody>
      </table>
      <p class="text-sm text-gray-400 mt-4">Total: {{ attendees.length }} registration(s)</p>
    </div>
  </div>
</template>

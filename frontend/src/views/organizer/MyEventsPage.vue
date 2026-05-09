<script setup>
import { ref, onMounted } from 'vue'
import api from '@/services/api'
import dayjs from 'dayjs'

const events = ref([])
const loading = ref(true)

onMounted(async () => {
  try {
    const { data } = await api.get('/events/my-events')
    events.value = data.events
  } finally {
    loading.value = false
  }
})

const statusColor = (s) => ({
  APPROVED: 'badge-green', PENDING_APPROVAL: 'badge-yellow',
  REJECTED: 'badge-red', CANCELLED: 'badge-red', DRAFT: 'bg-gray-100 text-gray-600'
}[s] || 'badge')

async function deleteEvent(eventId) {
  if (!confirm(
    "Are you sure you want to delete this event? " +
    "All attendee registrations will be cancelled."
  )) return
  try {
    await api.delete(`/events/${eventId}`)
    events.value = events.value.filter(e => e.id !== eventId)
  } catch (e) {
    alert("Failed to delete event. Please try again.")
  }
}
</script>

<template>
  <div class="max-w-5xl mx-auto px-4 py-8">
    <div class="flex items-center justify-between mb-6">
      <h1 class="font-display text-3xl font-bold">My Events</h1>
      <RouterLink to="/organizer/events/create" class="btn-accent">+ Create Event</RouterLink>
    </div>
    <div v-if="loading" class="text-center py-16 text-gray-400">Loading...</div>
    <div v-else-if="events.length === 0" class="text-center py-16 text-gray-400">
      <p class="text-lg mb-2">No events yet</p>
      <RouterLink to="/organizer/events/create" class="text-primary-600 underline">Create your first event</RouterLink>
    </div>
    <div v-else class="space-y-3">
      <div v-for="event in events" :key="event.id" class="card p-5 flex flex-col sm:flex-row items-start gap-4">
        <div class="flex-1">
          <h3 class="font-semibold text-gray-900">{{ event.title }}</h3>
          <p class="text-sm text-gray-500">{{ dayjs(event.start_date).format('MMM D, YYYY · h:mm A') }}</p>
          <span :class="statusColor(event.status)" class="mt-2 inline-block">{{ event.status.replace('_', ' ') }}</span>
        </div>
        <div class="flex gap-2">
          <RouterLink :to="`/organizer/events/${event.id}/edit`" class="btn-secondary text-xs">Edit</RouterLink>
          <RouterLink :to="`/organizer/events/${event.id}/attendees`" class="btn-secondary text-xs">Attendees</RouterLink>
          <button @click="deleteEvent(event.id)" class="btn-secondary text-xs text-red-600 border-red-200 hover:bg-red-50">Delete</button>
        </div>
      </div>
    </div>
  </div>
</template>

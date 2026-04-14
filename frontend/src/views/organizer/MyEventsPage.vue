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
        </div>
      </div>
    </div>
  </div>
</template>

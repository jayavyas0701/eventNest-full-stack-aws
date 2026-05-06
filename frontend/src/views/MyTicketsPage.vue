<script setup>
import { ref, onMounted } from 'vue'
import api from '@/services/api'
import dayjs from 'dayjs'

const tickets = ref([])
const loading = ref(true)

onMounted(async () => {
  try {
    const { data } = await api.get('/registrations/my-tickets')
    tickets.value = data.tickets
  } finally {
    loading.value = false
  }
})

function formatDate(d) { return dayjs(d).format('MMM D, YYYY · h:mm A') }

async function cancelRegistration(regId) {
  if (!confirm('Cancel this registration?')) return
  await api.delete(`/registrations/${regId}`)
  tickets.value = tickets.value.map(t => t.registration_id === regId ? { ...t, status: 'CANCELLED' } : t)
}

function calendarUrl(ticket) {
  const fmt = (d) => new Date(d).toISOString()
    .replace(/[-:]/g, "").split(".")[0] + "Z";
  const params = new URLSearchParams({
    action: "TEMPLATE",
    text: ticket.event.title,
    dates: `${fmt(ticket.event.start_date)}/${fmt(ticket.event.end_date)}`,
    details: `Your ticket code: ${ticket.ticket_code}`,
    location: ticket.event.is_online
      ? (ticket.event.online_url ?? "Online")
      : `${ticket.event.venue_name ?? ""}, ${ticket.event.city ?? ""}`.trim(),
  });
  return `https://calendar.google.com/calendar/render?${params.toString()}`;
}
</script>

<template>
  <div class="max-w-4xl mx-auto px-4 py-8">
    <h1 class="font-display text-3xl font-bold mb-6">My Tickets</h1>
    <div v-if="loading" class="text-center py-16 text-gray-400">Loading...</div>
    <div v-else-if="tickets.length === 0" class="text-center py-16 text-gray-400">
      <p class="text-lg mb-2">No tickets yet</p>
      <RouterLink to="/events" class="text-primary-600 underline">Browse events</RouterLink>
    </div>
    <div v-else class="space-y-4">
      <div v-for="ticket in tickets" :key="ticket.registration_id" class="card p-5 flex flex-col sm:flex-row gap-4">
        <div class="w-full sm:w-32 h-20 rounded-lg bg-gray-100 overflow-hidden flex-shrink-0">
          <img v-if="ticket.event.image_url" :src="ticket.event.image_url" class="w-full h-full object-cover" />
          <div v-else class="w-full h-full flex items-center justify-center text-2xl">🎉</div>
        </div>
        <div class="flex-1">
          <RouterLink :to="`/events/${ticket.event.slug}`" class="font-semibold text-gray-900 hover:text-primary-600">
            {{ ticket.event.title }}
          </RouterLink>
          <p class="text-sm text-gray-500 mt-1">{{ formatDate(ticket.event.start_date) }}</p>
          <p class="text-sm text-gray-500">{{ ticket.event.is_online ? 'Online' : ticket.event.city }}</p>
          <div class="flex items-center gap-3 mt-2">
            <span :class="ticket.status === 'CONFIRMED' ? 'badge-green' : 'badge-red'">{{ ticket.status }}</span>
            <span class="text-xs text-gray-400">{{ ticket.ticket_count }} ticket(s)</span>
          </div>
          <p v-if="ticket.ticket_code" class="text-xs text-gray-500 mt-2">
            Ticket code: <span class="font-mono font-semibold text-gray-700">{{ ticket.ticket_code }}</span>
          </p>
        </div>
        <div class="flex items-center gap-4">
          <a v-if="ticket.status === 'CONFIRMED'" :href="calendarUrl(ticket)" target="_blank" rel="noopener noreferrer" class="text-sm text-primary-600 hover:underline">
            📅 Add to Calendar
          </a>
          <button v-if="ticket.status === 'CONFIRMED'" @click="cancelRegistration(ticket.registration_id)" class="text-sm text-red-600 hover:underline">
            Cancel
          </button>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted, watch, nextTick } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useEventsStore } from '@/stores/events'
import { useAuthStore } from '@/stores/auth'
import dayjs from 'dayjs'
import 'leaflet/dist/leaflet.css'
import L from 'leaflet'
import iconUrl from 'leaflet/dist/images/marker-icon.png'
import iconRetinaUrl from 'leaflet/dist/images/marker-icon-2x.png'
import shadowUrl from 'leaflet/dist/images/marker-shadow.png'

L.Icon.Default.mergeOptions({
  iconRetinaUrl,
  iconUrl,
  shadowUrl,
})

const route = useRoute()
const router = useRouter()
const eventsStore = useEventsStore()
const auth = useAuthStore()

const event = ref(null)
const loading = ref(true)
const registering = ref(false)
const ticketCount = ref(1)
const registerError = ref('')
const registerSuccess = ref(false)
const registration = ref(null)

const formattedStart = computed(() => event.value ? dayjs(event.value.start_date).format('dddd, MMMM D, YYYY · h:mm A') : '')
const formattedEnd = computed(() => event.value ? dayjs(event.value.end_date).format('h:mm A') : '')
const spotsLeft = computed(() => event.value ? event.value.spots_remaining : 0)
const isSoldOut = computed(() => spotsLeft.value <= 0)

const googleCalendarUrl = computed(() => {
  if (!event.value) return '#'
  const start = dayjs(event.value.start_date).format('YYYYMMDDTHHmmss')
  const end = dayjs(event.value.end_date).format('YYYYMMDDTHHmmss')
  const params = new URLSearchParams({
    action: 'TEMPLATE',
    text: event.value.title,
    dates: `${start}/${end}`,
    details: event.value.short_description || event.value.description?.slice(0, 200) || '',
    location: event.value.venue_address || event.value.online_url || '',
  })
  return `https://calendar.google.com/calendar/render?${params}`
})

async function handleRegister() {
  if (!auth.isAuthenticated) {
    router.push({ name: 'Login', query: { redirect: route.fullPath } })
    return
  }
  registering.value = true
  registerError.value = ''
  try {
    const data = await eventsStore.registerForEvent(event.value.id, ticketCount.value)
    registration.value = data.registration
    registerSuccess.value = true
  } catch (err) {
    registerError.value = err.response?.data?.message || 'Registration failed'
  } finally {
    registering.value = false
  }
}

onMounted(async () => {
  try {
    event.value = await eventsStore.fetchEvent(route.params.slug)
  } finally {
    loading.value = false
  }
})

const mapContainer = ref(null)
watch(event, async (newEvent) => {
  if (newEvent && !newEvent.is_online && newEvent.venue_address) {
    await nextTick()
    if (mapContainer.value) {
      // Default to San Francisco if latitude/longitude are not set
      const lat = newEvent.latitude || 37.7749
      const lng = newEvent.longitude || -122.4194
      
      const map = L.map(mapContainer.value).setView([lat, lng], 13)
      L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
        attribution: '&copy; OpenStreetMap contributors'
      }).addTo(map)
      
      L.marker([lat, lng]).addTo(map)
        .bindPopup(`<b>${newEvent.venue_name || 'Event Venue'}</b><br>${newEvent.venue_address}`)
        .openPopup()
    }
  }
})
</script>

<template>
  <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
    <div v-if="loading" class="text-center py-20 text-gray-400">Loading event...</div>

    <div v-else-if="!event" class="text-center py-20">
      <h2 class="text-2xl font-bold text-gray-700 mb-2">Event not found</h2>
      <RouterLink to="/events" class="text-primary-600">Browse events</RouterLink>
    </div>

    <template v-else>
      <!-- Back link -->
      <RouterLink to="/events" class="inline-flex items-center text-sm text-gray-500 hover:text-primary-600 mb-6">
        ← Back to events
      </RouterLink>

      <div class="grid grid-cols-1 lg:grid-cols-3 gap-8">
        <!-- Main Content -->
        <div class="lg:col-span-2 space-y-6">
          <!-- Image -->
          <div class="aspect-[16/9] rounded-xl overflow-hidden bg-gray-100">
            <img v-if="event.image_url" :src="event.image_url" :alt="event.title" class="w-full h-full object-cover" />
            <div v-else class="w-full h-full flex items-center justify-center bg-gradient-to-br from-primary-100 to-primary-300">
              <span class="text-6xl">🎉</span>
            </div>
          </div>

          <!-- Title & Meta -->
          <div>
            <div class="flex items-center gap-2 mb-2">
              <span v-if="event.category" class="badge-blue">{{ event.category.name }}</span>
              <span :class="event.ticket_type === 'FREE' ? 'badge-green' : 'badge-yellow'">
                {{ event.ticket_type === 'FREE' ? 'Free' : `$${event.ticket_price}` }}
              </span>
            </div>
            <h1 class="font-display text-3xl md:text-4xl font-bold text-gray-900 mb-2">{{ event.title }}</h1>
            <p class="text-gray-600">{{ formattedStart }} – {{ formattedEnd }}</p>
          </div>

          <!-- Description -->
          <div>
            <h2 class="font-display text-xl font-semibold mb-3">About this event</h2>
            <div class="prose prose-gray max-w-none text-gray-700 whitespace-pre-line">{{ event.description }}</div>
          </div>

          <!-- Location / Map placeholder -->
          <div v-if="!event.is_online && event.venue_address">
            <h2 class="font-display text-xl font-semibold mb-3">Location</h2>
            <div class="bg-gray-100 rounded-xl p-4">
              <p class="font-medium">{{ event.venue_name }}</p>
              <p class="text-sm text-gray-600">{{ event.venue_address }}, {{ event.city }}, {{ event.state }} {{ event.zip_code }}</p>
              <div ref="mapContainer" class="mt-3 aspect-[16/7] rounded-lg z-0 relative">
              </div>
            </div>
          </div>
          <div v-else-if="event.is_online">
            <h2 class="font-display text-xl font-semibold mb-3">Online Event</h2>
            <p class="text-gray-600">This event will be held online. A link will be shared after registration.</p>
          </div>

          <!-- Organizer -->
          <div v-if="event.organizer">
            <h2 class="font-display text-xl font-semibold mb-3">Organizer</h2>
            <div class="flex items-center gap-3">
              <div class="w-12 h-12 rounded-full bg-primary-100 text-primary-700 flex items-center justify-center font-semibold">
                {{ event.organizer.first_name?.[0] }}{{ event.organizer.last_name?.[0] }}
              </div>
              <div>
                <p class="font-medium">{{ event.organizer.first_name }} {{ event.organizer.last_name }}</p>
                <p class="text-sm text-gray-500">Event Organizer</p>
              </div>
            </div>
          </div>
        </div>

        <!-- Sidebar: Registration -->
        <div class="lg:col-span-1">
          <div class="sticky top-24 bg-white rounded-xl border border-gray-200 p-6 space-y-4">
            <h3 class="font-display text-lg font-semibold">Register</h3>

            <div class="text-sm text-gray-600 space-y-1">
              <p><strong>{{ spotsLeft }}</strong> spots remaining out of {{ event.capacity }}</p>
              <div class="w-full bg-gray-200 rounded-full h-2">
                <div
                  class="bg-primary-500 h-2 rounded-full transition-all"
                  :style="{ width: `${Math.min(100, ((event.capacity - spotsLeft) / event.capacity) * 100)}%` }"
                />
              </div>
            </div>

            <div v-if="registerSuccess" class="bg-green-50 border border-green-200 rounded-lg p-4 text-sm text-green-800">
              <p class="font-medium">You're registered.</p>
              <p v-if="registration?.ticket_code" class="mt-1">
                Ticket code: <span class="font-mono font-semibold">{{ registration.ticket_code }}</span>
              </p>
              <a :href="googleCalendarUrl" target="_blank" class="block mt-2 text-primary-600 underline">
                Add to Google Calendar
              </a>
            </div>

            <template v-else>
              <div v-if="event.ticket_type === 'PAID'" class="text-2xl font-bold text-gray-900">
                ${{ event.ticket_price }} <span class="text-sm font-normal text-gray-500">per ticket</span>
              </div>

              <div>
                <label class="text-sm font-medium text-gray-700 mb-1 block">Tickets</label>
                <select v-model="ticketCount" class="input-field">
                  <option v-for="n in Math.min(10, spotsLeft)" :key="n" :value="n">{{ n }}</option>
                </select>
              </div>

              <div v-if="event.ticket_type === 'PAID'" class="text-sm text-gray-600">
                Total: <strong>${{ (event.ticket_price * ticketCount).toFixed(2) }}</strong>
              </div>

              <p v-if="registerError" class="text-sm text-red-600">{{ registerError }}</p>

              <button
                @click="handleRegister"
                :disabled="isSoldOut || registering"
                class="btn-primary w-full py-3"
              >
                {{ isSoldOut ? 'Sold Out' : registering ? 'Registering...' : 'Register Now' }}
              </button>

              <a :href="googleCalendarUrl" target="_blank" rel="noopener" class="btn-secondary w-full text-center block">
                📅 Add to Google Calendar
              </a>
            </template>
          </div>
        </div>
      </div>
    </template>
  </div>
</template>

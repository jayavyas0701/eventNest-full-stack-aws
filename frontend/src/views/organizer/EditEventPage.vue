<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { useEventsStore } from '@/stores/events'

const props = defineProps({ id: String })
const eventsStore = useEventsStore()
const router = useRouter()
const submitting = ref(false)
const loading = ref(true)
const error = ref('')

const form = ref({
  title: '', description: '', short_description: '',
  start_date: '', end_date: '', timezone: 'America/Los_Angeles',
  venue_name: '', venue_address: '', city: '', state: '', zip_code: '',
  is_online: false, online_url: '', capacity: 100,
  category_id: '', ticket_type: 'FREE', ticket_price: 0, image_url: '',
})

onMounted(async () => {
  try {
    await eventsStore.fetchCategories()
    const event = await eventsStore.fetchEvent(props.id)
    
    // Format dates for datetime-local input
    const formatDateTime = (isoString) => {
      if (!isoString) return ''
      const date = new Date(isoString)
      return new Date(date.getTime() - date.getTimezoneOffset() * 60000).toISOString().slice(0, 16)
    }

    form.value = {
      title: event.title || '',
      description: event.description || '',
      short_description: event.short_description || '',
      start_date: formatDateTime(event.start_date),
      end_date: formatDateTime(event.end_date),
      timezone: event.timezone || 'America/Los_Angeles',
      venue_name: event.venue_name || '',
      venue_address: event.venue_address || '',
      city: event.city || '',
      state: event.state || '',
      zip_code: event.zip_code || '',
      is_online: event.is_online || false,
      online_url: event.online_url || '',
      capacity: event.capacity || 100,
      category_id: event.category_id || '',
      ticket_type: event.ticket_type || 'FREE',
      ticket_price: event.ticket_price || 0,
      image_url: event.image_url || '',
    }
  } catch (err) {
    error.value = 'Failed to load event data.'
  } finally {
    loading.value = false
  }
})

async function handleSubmit() {
  submitting.value = true
  error.value = ''
  try {
    const payload = { ...form.value }
    if (payload.start_date) payload.start_date = new Date(payload.start_date).toISOString()
    if (payload.end_date) payload.end_date = new Date(payload.end_date).toISOString()
    Object.keys(payload).forEach((k) => {
      if (payload[k] === '' || payload[k] === null) delete payload[k]
    })
    await eventsStore.updateEvent(props.id, payload)
    router.push({ name: 'OrganizerEvents' })
  } catch (err) {
    error.value = err.response?.data?.message || 'Failed to update event'
  } finally {
    submitting.value = false
  }
}

async function handleDelete() {
  if (!confirm('Are you sure you want to delete this event?')) return
  try {
    await eventsStore.deleteEvent(props.id)
    router.push({ name: 'OrganizerEvents' })
  } catch (err) {
    error.value = err.response?.data?.message || 'Failed to delete event'
  }
}
</script>

<template>
  <div class="max-w-3xl mx-auto px-4 py-8">
    <div class="flex items-center justify-between mb-6">
      <h1 class="font-display text-3xl font-bold">Edit Event</h1>
      <button @click="handleDelete" class="btn-secondary text-red-600 border-red-200 hover:bg-red-50">Delete Event</button>
    </div>

    <div v-if="loading" class="text-center py-16 text-gray-400">Loading event data...</div>

    <div v-else class="bg-white rounded-xl border border-gray-200 p-8 space-y-5">
      <div>
        <label class="block text-sm font-medium text-gray-700 mb-1">Event Title *</label>
        <input v-model="form.title" class="input-field" placeholder="e.g. Bay Area Tech Meetup" />
      </div>
      <div>
        <label class="block text-sm font-medium text-gray-700 mb-1">Category *</label>
        <select v-model="form.category_id" class="input-field">
          <option value="" disabled>Select a category</option>
          <option v-for="cat in eventsStore.categories" :key="cat.id" :value="cat.id">{{ cat.name }}</option>
        </select>
      </div>
      <div>
        <label class="block text-sm font-medium text-gray-700 mb-1">Description *</label>
        <textarea v-model="form.description" class="input-field h-32" placeholder="Tell people about your event..."></textarea>
      </div>
      <div>
        <label class="block text-sm font-medium text-gray-700 mb-1">Short Description</label>
        <input v-model="form.short_description" class="input-field" placeholder="A one-liner for search results" maxlength="300" />
      </div>
      <div class="grid grid-cols-2 gap-4">
        <div>
          <label class="block text-sm font-medium text-gray-700 mb-1">Start Date & Time *</label>
          <input v-model="form.start_date" type="datetime-local" class="input-field" />
        </div>
        <div>
          <label class="block text-sm font-medium text-gray-700 mb-1">End Date & Time *</label>
          <input v-model="form.end_date" type="datetime-local" class="input-field" />
        </div>
      </div>
      <div class="flex items-center gap-3">
        <input v-model="form.is_online" type="checkbox" id="is-online" class="rounded" />
        <label for="is-online" class="text-sm text-gray-700">This is an online event</label>
      </div>
      <template v-if="form.is_online">
        <div>
          <label class="block text-sm font-medium text-gray-700 mb-1">Online URL</label>
          <input v-model="form.online_url" class="input-field" placeholder="https://zoom.us/j/..." />
        </div>
      </template>
      <template v-else>
        <div class="grid grid-cols-2 gap-4">
          <div><label class="block text-sm font-medium text-gray-700 mb-1">Venue Name</label><input v-model="form.venue_name" class="input-field" /></div>
          <div><label class="block text-sm font-medium text-gray-700 mb-1">Address</label><input v-model="form.venue_address" class="input-field" /></div>
        </div>
        <div class="grid grid-cols-3 gap-4">
          <div><label class="block text-sm font-medium text-gray-700 mb-1">City</label><input v-model="form.city" class="input-field" /></div>
          <div><label class="block text-sm font-medium text-gray-700 mb-1">State</label><input v-model="form.state" class="input-field" /></div>
          <div><label class="block text-sm font-medium text-gray-700 mb-1">Zip</label><input v-model="form.zip_code" class="input-field" /></div>
        </div>
      </template>
      <div class="grid grid-cols-2 gap-4">
        <div><label class="block text-sm font-medium text-gray-700 mb-1">Capacity *</label><input v-model.number="form.capacity" type="number" min="1" class="input-field" /></div>
        <div>
          <label class="block text-sm font-medium text-gray-700 mb-1">Ticket Type</label>
          <select v-model="form.ticket_type" class="input-field"><option value="FREE">Free</option><option value="PAID">Paid (mock)</option></select>
        </div>
      </div>
      <div v-if="form.ticket_type === 'PAID'">
        <label class="block text-sm font-medium text-gray-700 mb-1">Ticket Price ($)</label>
        <input v-model.number="form.ticket_price" type="number" min="0" step="0.01" class="input-field w-40" />
      </div>
      <div>
        <label class="block text-sm font-medium text-gray-700 mb-1">Image URL</label>
        <input v-model="form.image_url" class="input-field" placeholder="https://..." />
      </div>
      <p v-if="error" class="text-sm text-red-600">{{ error }}</p>
      <button @click="handleSubmit" :disabled="submitting" class="btn-primary w-full py-3">
        {{ submitting ? 'Saving...' : 'Save Changes' }}
      </button>
    </div>
  </div>
</template>

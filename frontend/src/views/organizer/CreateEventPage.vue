<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { useEventsStore } from '@/stores/events'

const eventsStore = useEventsStore()
const router = useRouter()
const submitting = ref(false)

const todayMin = new Date().toISOString().slice(0, 16)

const FIELD_LABELS = {
  title: 'Title',
  description: 'Description',
  short_description: 'Short description',
  start_date: 'Start date',
  end_date: 'End date',
  timezone: 'Timezone',
  category_id: 'Category',
  venue_name: 'Venue name',
  venue_address: 'Address',
  city: 'City',
  state: 'State',
  zip_code: 'Zip',
  capacity: 'Capacity',
  ticket_type: 'Ticket type',
  ticket_price: 'Ticket price',
  image_url: 'Image URL',
  online_url: 'Online URL',
  is_online: 'Online event',
}

function fieldLabel(key) {
  return FIELD_LABELS[key] || key.replace(/_/g, ' ')
}

function formatValidationErrors(details) {
  if (!details || typeof details !== 'object') return null
  const lines = []
  for (const [key, msgs] of Object.entries(details)) {
    const text = Array.isArray(msgs) ? msgs.join(' ') : String(msgs)
    lines.push(`${fieldLabel(key)}: ${text}`)
  }
  return lines.length ? lines : null
}

function formatSubmitError(err) {
  const data = err.response?.data
  if (!data) return err.message || 'Failed to create event'
  const fromDetails = formatValidationErrors(data.details)
  if (fromDetails) return fromDetails
  return data.message || data.error || 'Failed to create event'
}

/** String for generic errors, or string[] for field validation from API */
const error = ref('')
const errorList = computed(() => (Array.isArray(error.value) ? error.value : null))
const errorText = computed(() =>
  !Array.isArray(error.value) && error.value ? error.value : ''
)

const form = ref({
  title: '', description: '', short_description: '',
  start_date: '', end_date: '', timezone: 'America/Los_Angeles',
  venue_name: '', venue_address: '', city: '', state: '', zip_code: '',
  is_online: false, online_url: '', capacity: 100,
  category_id: '', ticket_type: 'FREE', ticket_price: 0, image_url: '',
})

onMounted(() => eventsStore.fetchCategories())

async function handleSubmit() {
  submitting.value = true
  error.value = ''
  try {
    const payload = { ...form.value }
    if (payload.start_date) payload.start_date = new Date(payload.start_date).toISOString()
    if (payload.end_date) payload.end_date = new Date(payload.end_date).toISOString()
    await eventsStore.createEvent(payload)
    router.push({ name: 'OrganizerEvents' })
  } catch (err) {
    error.value = formatSubmitError(err)
  } finally {
    submitting.value = false
  }
}
</script>

<template>
  <div class="max-w-3xl mx-auto px-4 py-8">
    <h1 class="font-display text-3xl font-bold mb-6">Create Event</h1>
    <div class="bg-white rounded-xl border border-gray-200 p-8 space-y-5">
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
          <input v-model="form.start_date" type="datetime-local" :min="todayMin" class="input-field" />
        </div>
        <div>
          <label class="block text-sm font-medium text-gray-700 mb-1">End Date & Time *</label>
          <input v-model="form.end_date" type="datetime-local" :min="form.start_date || todayMin" class="input-field" />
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
      <ul
        v-if="errorList?.length"
        class="text-sm text-red-600 list-disc list-inside space-y-1 rounded-lg border border-red-200 bg-red-50 px-4 py-3"
      >
        <li v-for="(line, i) in errorList" :key="i">{{ line }}</li>
      </ul>
      <p v-else-if="errorText" class="text-sm text-red-600">{{ errorText }}</p>
      <button @click="handleSubmit" :disabled="submitting" class="btn-primary w-full py-3">
        {{ submitting ? 'Creating...' : 'Create Event' }}
      </button>
      <p class="text-xs text-gray-400 text-center">Your event will be reviewed by an admin before it goes live.</p>
    </div>
  </div>
</template>

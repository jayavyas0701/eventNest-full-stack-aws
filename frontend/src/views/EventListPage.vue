<script setup>
import { ref, onMounted, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useEventsStore } from '@/stores/events'
import EventCard from '@/components/events/EventCard.vue'

const route = useRoute()
const router = useRouter()
const eventsStore = useEventsStore()

const searchQuery = ref(route.query.q || '')
const selectedCategory = ref(route.query.category || '')
const selectedType = ref(route.query.ticket_type || '')
const currentPage = ref(Number(route.query.page) || 1)

async function loadEvents() {
  const params = { page: currentPage.value, per_page: 12 }
  if (searchQuery.value) params.q = searchQuery.value
  if (selectedCategory.value) params.category = selectedCategory.value
  if (selectedType.value) params.ticket_type = selectedType.value
  await eventsStore.fetchEvents(params)
}

function applyFilters() {
  currentPage.value = 1
  const query = {}
  if (searchQuery.value) query.q = searchQuery.value
  if (selectedCategory.value) query.category = selectedCategory.value
  if (selectedType.value) query.ticket_type = selectedType.value
  router.push({ query })
  loadEvents()
}

function clearFilters() {
  searchQuery.value = ''
  selectedCategory.value = ''
  selectedType.value = ''
  applyFilters()
}

function goToPage(page) {
  currentPage.value = page
  loadEvents()
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

onMounted(async () => {
  await eventsStore.fetchCategories()
  await loadEvents()
})

watch(() => route.query, () => {
  searchQuery.value = route.query.q || ''
  selectedCategory.value = route.query.category || ''
  selectedType.value = route.query.ticket_type || ''
  loadEvents()
})
</script>

<template>
  <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
    <h1 class="font-display text-3xl font-bold mb-6">Browse Events</h1>

    <!-- Search & Filters -->
    <div class="bg-white rounded-xl border border-gray-200 p-4 mb-8">
      <div class="flex flex-col sm:flex-row gap-3">
        <input
          v-model="searchQuery"
          type="text"
          placeholder="Search events..."
          class="input-field flex-1"
          @keyup.enter="applyFilters"
        />
        <select v-model="selectedCategory" class="input-field sm:w-48">
          <option value="">All Categories</option>
          <option v-for="cat in eventsStore.categories" :key="cat.id" :value="cat.slug">
            {{ cat.name }}
          </option>
        </select>
        <select v-model="selectedType" class="input-field sm:w-36">
          <option value="">All Types</option>
          <option value="FREE">Free</option>
          <option value="PAID">Paid</option>
        </select>
        <button @click="applyFilters" class="btn-primary">Search</button>
        <button @click="clearFilters" class="btn-secondary">Clear</button>
      </div>
    </div>

    <!-- Results -->
    <div v-if="eventsStore.loading" class="text-center py-16 text-gray-400">Loading...</div>

    <div v-else-if="eventsStore.events.length === 0" class="text-center py-16 text-gray-400">
      <p class="text-lg mb-2">No events found</p>
      <p>Try adjusting your search or filters.</p>
    </div>

    <template v-else>
      <p class="text-sm text-gray-500 mb-4">{{ eventsStore.total }} event{{ eventsStore.total !== 1 ? 's' : '' }} found</p>
      <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6">
        <EventCard v-for="event in eventsStore.events" :key="event.id" :event="event" />
      </div>

      <!-- Pagination -->
      <div v-if="eventsStore.totalPages > 1" class="flex justify-center gap-2 mt-10">
        <button
          v-for="page in eventsStore.totalPages"
          :key="page"
          @click="goToPage(page)"
          class="w-10 h-10 rounded-lg text-sm font-medium transition-colors"
          :class="page === currentPage ? 'bg-primary-600 text-white' : 'bg-white border border-gray-300 text-gray-600 hover:bg-gray-50'"
        >
          {{ page }}
        </button>
      </div>
    </template>
  </div>
</template>

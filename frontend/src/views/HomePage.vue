<script setup>
import { ref, onMounted } from 'vue'
import { useEventsStore } from '@/stores/events'
import EventCard from '@/components/events/EventCard.vue'

const eventsStore = useEventsStore()
const featuredEvents = ref([])
const categories = ref([])

onMounted(async () => {
  await Promise.all([
    eventsStore.fetchEvents({ per_page: 6 }).then((d) => (featuredEvents.value = d.events)),
    eventsStore.fetchCategories().then((d) => (categories.value = d)),
  ])
})
</script>

<template>
  <div>
    <!-- Hero -->
    <section class="bg-gradient-to-br from-primary-700 via-primary-600 to-primary-800 text-white">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-20 md:py-28">
        <div class="max-w-2xl">
          <h1 class="font-display text-4xl md:text-5xl font-extrabold leading-tight mb-4">
            Discover events that<br />
            <span class="text-primary-200">inspire you</span>
          </h1>
          <p class="text-lg text-primary-100 mb-8">
            Find local meetups, workshops, concerts, and conferences — or create your own event and bring people together.
          </p>
          <div class="flex flex-col sm:flex-row gap-3">
            <RouterLink to="/events" class="btn bg-white text-primary-700 hover:bg-primary-50 font-semibold px-8 py-3">
              Browse Events
            </RouterLink>
            <RouterLink to="/signup" class="btn border-2 border-white/30 text-white hover:bg-white/10 px-8 py-3">
              Create an Event
            </RouterLink>
          </div>
        </div>
      </div>
    </section>

    <!-- Categories -->
    <section class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
      <h2 class="font-display text-2xl font-bold mb-6">Explore by Category</h2>
      <div class="grid grid-cols-2 sm:grid-cols-4 gap-3">
        <RouterLink
          v-for="cat in categories"
          :key="cat.id"
          :to="`/events?category=${cat.slug}`"
          class="flex items-center gap-3 p-4 rounded-xl border border-gray-200 bg-white hover:border-primary-300 hover:shadow-sm transition-all"
        >
          <span class="text-2xl">{{ { technology: '💻', music: '🎵', business: '💼', 'sports-fitness': '🏃', 'food-drink': '🍕', 'arts-culture': '🎨', education: '📚', community: '🤝' }[cat.slug] || '📌' }}</span>
          <span class="text-sm font-medium text-gray-700">{{ cat.name }}</span>
        </RouterLink>
      </div>
    </section>

    <!-- Featured Events -->
    <section class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 pb-16">
      <div class="flex items-center justify-between mb-6">
        <h2 class="font-display text-2xl font-bold">Upcoming Events</h2>
        <RouterLink to="/events" class="text-sm font-medium text-primary-600 hover:text-primary-700">
          View all →
        </RouterLink>
      </div>
      <div v-if="eventsStore.loading" class="text-center py-12 text-gray-400">Loading events...</div>
      <div v-else class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6">
        <EventCard v-for="event in featuredEvents" :key="event.id" :event="event" />
      </div>
      <div v-if="!eventsStore.loading && featuredEvents.length === 0" class="text-center py-12 text-gray-400">
        <p class="text-lg mb-2">No events yet!</p>
        <p>Be the first to <RouterLink to="/organizer/events/create" class="text-primary-600 underline">create one</RouterLink>.</p>
      </div>
    </section>
  </div>
</template>

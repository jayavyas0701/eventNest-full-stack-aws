<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { useEventsStore } from '@/stores/events'
import EventCard from '@/components/events/EventCard.vue'

const eventsStore = useEventsStore()
const router = useRouter()
const featuredEvents = ref([])
const categories = ref([])
const search = ref('')

onMounted(async () => {
  await Promise.all([
    eventsStore.fetchEvents({ per_page: 6 }).then((d) => (featuredEvents.value = d.events)),
    eventsStore.fetchCategories().then((d) => (categories.value = d)),
  ])
})

function handleHeroSearch() {
  router.push({ name: 'EventList', query: search.value ? { q: search.value } : {} })
}

const categoryIcons = {
  technology: '💻', music: '🎵', business: '💼', 'sports-fitness': '🏃',
  'food-drink': '🍕', 'arts-culture': '🎨', education: '📚', community: '🤝',
}
</script>

<template>
  <div>
    <!-- Hero -->
    <section class="relative overflow-hidden bg-gradient-to-br from-primary-800 via-primary-700 to-accent-600 text-white">
      <!-- Decorative pattern -->
      <div
        class="absolute inset-0 opacity-10"
        style="background-image: radial-gradient(circle at 1px 1px, white 1px, transparent 0); background-size: 28px 28px;"
      />
      <div class="absolute -top-32 -right-32 w-96 h-96 rounded-full bg-white/10 blur-3xl" />
      <div class="absolute -bottom-32 -left-32 w-96 h-96 rounded-full bg-accent-500/30 blur-3xl" />

      <div class="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-20 md:py-28">
        <div class="max-w-3xl">
          <p class="text-xs uppercase tracking-[0.3em] text-primary-200 mb-4 font-semibold">
            Events that move you
          </p>
          <h1 class="font-display text-4xl md:text-6xl font-extrabold leading-[1.05] mb-6 tracking-tight">
            Discover events<br />
            <span class="bg-gradient-to-r from-amber-300 via-orange-300 to-pink-300 bg-clip-text text-transparent">
              that inspire you
            </span>
          </h1>
          <p class="text-lg md:text-xl text-primary-100/90 mb-8 max-w-2xl leading-relaxed">
            Find local meetups, workshops, concerts, and conferences — or create your own event and bring people together.
          </p>

          <!-- Search bar -->
          <form
            @submit.prevent="handleHeroSearch"
            class="flex flex-col sm:flex-row gap-2 bg-white/10 backdrop-blur-md p-2 rounded-2xl border border-white/20 max-w-2xl shadow-xl"
          >
            <input
              v-model="search"
              type="text"
              placeholder="Search events, topics, or organizers..."
              class="flex-1 bg-transparent text-white placeholder-white/60 px-4 py-3 focus:outline-none"
            />
            <button
              type="submit"
              class="bg-white text-primary-700 hover:bg-primary-50 font-semibold px-6 py-3 rounded-xl transition-colors"
            >
              Search
            </button>
          </form>

          <div class="mt-8 flex flex-wrap items-center gap-4 text-sm text-primary-100/80">
            <RouterLink to="/events" class="hover:text-white transition-colors underline-offset-4 hover:underline">
              Browse all events →
            </RouterLink>
            <span class="opacity-40">·</span>
            <RouterLink to="/signup" class="hover:text-white transition-colors underline-offset-4 hover:underline">
              Become an organizer
            </RouterLink>
          </div>
        </div>
      </div>
    </section>

    <!-- Categories -->
    <section class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-14">
      <div class="flex items-end justify-between mb-6">
        <div>
          <p class="text-xs uppercase tracking-[0.2em] text-accent-600 font-semibold mb-1">Browse</p>
          <h2 class="font-display text-2xl md:text-3xl font-bold text-gray-900">Explore by category</h2>
        </div>
      </div>
      <div class="grid grid-cols-2 sm:grid-cols-4 lg:grid-cols-8 gap-3">
        <RouterLink
          v-for="cat in categories"
          :key="cat.id"
          :to="`/events?category=${cat.slug}`"
          class="flex flex-col items-center gap-2 p-4 rounded-xl border border-gray-100 bg-white hover:border-primary-300 hover:shadow-md hover:-translate-y-0.5 transition-all"
        >
          <span class="text-2xl">{{ categoryIcons[cat.slug] || '📌' }}</span>
          <span class="text-xs font-medium text-gray-700 text-center leading-tight">{{ cat.name }}</span>
        </RouterLink>
      </div>
    </section>

    <!-- Featured Events -->
    <section class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 pb-20">
      <div class="flex items-end justify-between mb-6">
        <div>
          <p class="text-xs uppercase tracking-[0.2em] text-accent-600 font-semibold mb-1">Don't miss out</p>
          <h2 class="font-display text-2xl md:text-3xl font-bold text-gray-900">Upcoming events</h2>
        </div>
        <RouterLink
          to="/events"
          class="text-sm font-semibold text-primary-700 hover:text-primary-800"
        >
          View all →
        </RouterLink>
      </div>
      <div v-if="eventsStore.loading" class="text-center py-16 text-gray-400">Loading events...</div>
      <div v-else class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6">
        <EventCard v-for="event in featuredEvents" :key="event.id" :event="event" />
      </div>
      <div v-if="!eventsStore.loading && featuredEvents.length === 0" class="text-center py-16 text-gray-400">
        <p class="text-lg mb-2">No events yet!</p>
        <p>Be the first to <RouterLink to="/organizer/events/create" class="text-primary-600 underline">create one</RouterLink>.</p>
      </div>
    </section>
  </div>
</template>

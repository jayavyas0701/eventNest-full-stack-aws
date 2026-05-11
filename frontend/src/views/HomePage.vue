<script setup>
import { ref, onMounted, computed } from 'vue'
import { useEventsStore } from '@/stores/events'
import { useAuthStore } from '@/stores/auth'
import EventCard from '@/components/events/EventCard.vue'

const eventsStore = useEventsStore()
const auth = useAuthStore()

/** Match navbar: organizers go to create flow; guests go to sign up (signup sends logged-in users home). */
const createEventTarget = computed(() =>
  auth.isOrganizer ? '/organizer/events/create' : '/signup'
)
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
    <!-- Hero: photo + layered gradient (readable text, still “premium” EventNest blue) -->
    <section class="relative isolate min-h-[420px] md:min-h-[520px] flex items-center text-white overflow-hidden">
      <div class="absolute inset-0 -z-20">
        <img
          src="https://images.unsplash.com/photo-1470229722913-7c0e2dbbafd3?auto=format&fit=crop&w=2000&q=85"
          alt=""
          width="2000"
          height="1333"
          class="h-full w-full min-h-[520px] object-cover object-center"
          loading="eager"
          decoding="async"
        />
      </div>
      <!-- Readability: left-heavy wash + subtle vignette -->
      <div
        class="absolute inset-0 -z-10 bg-gradient-to-br from-primary-900/95 via-primary-800/85 to-indigo-950/60"
        aria-hidden="true"
      />
      <div class="absolute inset-0 -z-10 bg-[radial-gradient(ellipse_120%_80%_at_70%_-20%,rgba(99,102,241,0.35),transparent_55%)]" aria-hidden="true" />
      <div class="absolute inset-0 -z-10 ring-1 ring-inset ring-white/10" aria-hidden="true" />
      <div class="max-w-7xl w-full mx-auto px-4 sm:px-6 lg:px-8 py-16 md:py-24 relative z-10">
        <div class="max-w-2xl">
          <p class="inline-flex items-center gap-2 text-xs font-semibold uppercase tracking-[0.2em] text-amber-200/95 mb-4">
            <span class="h-px w-8 bg-amber-300/80" aria-hidden="true" />
            Live experiences
          </p>
          <h1 class="font-display text-4xl md:text-5xl lg:text-[3.25rem] font-extrabold leading-tight mb-4 drop-shadow-sm">
            Discover events that<br />
            <span class="text-transparent bg-clip-text bg-gradient-to-r from-white via-primary-100 to-primary-200">
              inspire you
            </span>
          </h1>
          <p class="text-lg md:text-xl text-primary-100/95 mb-8 max-w-xl leading-relaxed">
            Find local meetups, workshops, concerts, and conferences — or create your own event and bring people together.
          </p>
          <div class="flex flex-col sm:flex-row gap-3">
            <RouterLink
              to="/events"
              class="btn bg-white text-primary-800 hover:bg-primary-50 font-semibold px-8 py-3 shadow-lg shadow-primary-900/30"
            >
              Browse Events
            </RouterLink>
            <RouterLink
              :to="createEventTarget"
              class="btn border-2 border-white/40 text-white hover:bg-white/10 backdrop-blur-[2px] px-8 py-3"
            >
              Create an Event
            </RouterLink>
          </div>
        </div>
      </div>
      <!-- Soft blend into next section -->
      <div
        class="pointer-events-none absolute bottom-0 left-0 right-0 h-24 bg-gradient-to-t from-white to-transparent z-[1]"
        aria-hidden="true"
      />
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

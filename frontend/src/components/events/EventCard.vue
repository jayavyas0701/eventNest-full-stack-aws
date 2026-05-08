<script setup>
import { computed } from 'vue'
import dayjs from 'dayjs'
import EventImage from './EventImage.vue'

const props = defineProps({
  event: { type: Object, required: true },
})

const dateMonth = computed(() => dayjs(props.event.start_date).format('MMM').toUpperCase())
const dateDay = computed(() => dayjs(props.event.start_date).format('D'))
const dateLine = computed(() => dayjs(props.event.start_date).format('ddd, MMM D · h:mm A'))
const locationText = computed(() => {
  if (props.event.is_online) return 'Online event'
  return [props.event.venue_name, props.event.city].filter(Boolean).join(', ') || 'Location TBA'
})
const priceLabel = computed(() =>
  props.event.ticket_type === 'FREE' ? 'Free' : `$${Number(props.event.ticket_price).toFixed(0)}`,
)
</script>

<template>
  <RouterLink
    :to="`/events/${event.slug}`"
    class="group block bg-white rounded-2xl border border-gray-100 shadow-sm hover:shadow-xl hover:-translate-y-0.5 transition-all duration-300 overflow-hidden"
  >
    <div class="aspect-[16/10] relative">
      <EventImage :event="event" />
      <!-- Date chip -->
      <div class="absolute top-3 left-3 bg-white/95 backdrop-blur rounded-lg px-2.5 py-1.5 text-center shadow-sm">
        <div class="text-[10px] font-bold text-accent-600 leading-none tracking-wider">{{ dateMonth }}</div>
        <div class="text-base font-display font-bold text-gray-900 leading-none mt-0.5">{{ dateDay }}</div>
      </div>
      <!-- Price chip -->
      <span
        class="absolute top-3 right-3 bg-white/95 backdrop-blur text-gray-900 text-xs font-semibold px-2.5 py-1 rounded-full shadow-sm"
      >
        {{ priceLabel }}
      </span>
    </div>

    <div class="p-5">
      <p class="text-[11px] font-semibold uppercase tracking-wider text-accent-600 mb-1.5">
        {{ dateLine }}
      </p>
      <h3
        class="font-display font-bold text-lg text-gray-900 leading-snug line-clamp-2 mb-1.5 group-hover:text-primary-700 transition-colors"
      >
        {{ event.title }}
      </h3>
      <p class="text-sm text-gray-500 line-clamp-1 mb-3">{{ locationText }}</p>

      <div class="flex items-center justify-between pt-3 border-t border-gray-100">
        <div v-if="event.organizer" class="flex items-center gap-2 min-w-0">
          <div
            class="w-6 h-6 rounded-full bg-gradient-to-br from-primary-400 to-primary-600 text-white flex items-center justify-center text-[10px] font-bold flex-shrink-0"
          >
            {{ event.organizer.first_name?.[0] }}{{ event.organizer.last_name?.[0] }}
          </div>
          <span class="text-xs text-gray-500 truncate">
            {{ event.organizer.first_name }} {{ event.organizer.last_name }}
          </span>
        </div>
        <span
          v-if="event.category"
          class="text-[10px] uppercase tracking-wider font-semibold text-gray-400"
        >
          {{ event.category.name }}
        </span>
      </div>
    </div>
  </RouterLink>
</template>

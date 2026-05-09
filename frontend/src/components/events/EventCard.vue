<script setup>
import { computed } from 'vue'
import dayjs from 'dayjs'

const props = defineProps({
  event: { type: Object, required: true },
})

const formattedDate = computed(() => dayjs(props.event.start_date).format('ddd, MMM D · h:mm A'))
const locationText = computed(() => {
  if (props.event.is_online) return 'Online Event'
  return [props.event.venue_name, props.event.city].filter(Boolean).join(', ')
})
</script>

<template>
  <RouterLink :to="`/events/${event.slug}`" class="card group block">
    <!-- Image -->
    <div class="aspect-[16/9] bg-gray-100 relative overflow-hidden">
      <img
        v-if="event.image_url"
        :src="event.image_url"
        :alt="event.title"
        class="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300"
      />
      <div v-else class="w-full h-full flex items-center justify-center bg-gradient-to-br from-primary-100 to-primary-200">
        <span class="text-4xl">🎉</span>
      </div>
      <!-- Category badge -->
      <span
        v-if="event.category"
        class="absolute top-3 left-3 badge-blue text-xs"
      >
        {{ event.category.name }}
      </span>
      <!-- Price badge -->
      <span class="absolute top-3 right-3 badge text-xs" :class="event.ticket_type === 'FREE' ? 'badge-green' : 'bg-white text-gray-800 shadow-sm'">
        {{ event.ticket_type === 'FREE' ? 'Free' : `$${event.ticket_price}` }}
      </span>
    </div>

    <!-- Content -->
    <div class="p-4">
      <p class="text-xs font-semibold text-primary-600 mb-1">{{ formattedDate }}</p>
      <h3 class="font-display font-semibold text-base text-gray-900 line-clamp-2 mb-1 group-hover:text-primary-700 transition-colors">
        {{ event.title }}
      </h3>
      <p class="text-sm text-gray-500 mb-2">{{ locationText }}</p>
      <p v-if="event.short_description" class="text-sm text-gray-600 line-clamp-2">
        {{ event.short_description }}
      </p>
      <div v-if="event.organizer" class="mt-3 flex items-center gap-2 text-xs text-gray-400">
        <div class="w-5 h-5 rounded-full bg-gray-200 flex items-center justify-center text-[10px] font-semibold text-gray-600">
          {{ event.organizer.first_name?.[0] }}
        </div>
        <span>{{ event.organizer.first_name }} {{ event.organizer.last_name }}</span>
      </div>
    </div>
  </RouterLink>
</template>

import { defineStore } from 'pinia'
import { ref } from 'vue'
import api from '@/services/api'

export const useEventsStore = defineStore('events', () => {
  const events = ref([])
  const currentEvent = ref(null)
  const categories = ref([])
  const totalPages = ref(0)
  const total = ref(0)
  const loading = ref(false)

  async function fetchEvents(params = {}) {
    loading.value = true
    try {
      const { data } = await api.get('/events', { params })
      events.value = data.events
      total.value = data.total
      totalPages.value = data.total_pages
      return data
    } finally {
      loading.value = false
    }
  }

  async function fetchEvent(slug) {
    loading.value = true
    try {
      const { data } = await api.get(`/events/${slug}`)
      currentEvent.value = data
      return data
    } finally {
      loading.value = false
    }
  }

  async function fetchCategories() {
    const { data } = await api.get('/events/categories')
    categories.value = data
    return data
  }

  async function createEvent(eventData) {
    const { data } = await api.post('/events', eventData)
    return data
  }

  async function updateEvent(id, eventData) {
    const { data } = await api.put(`/events/${id}`, eventData)
    return data
  }

  async function deleteEvent(id) {
    await api.delete(`/events/${id}`)
  }

  async function registerForEvent(eventId, ticketCount = 1) {
    const { data } = await api.post('/registrations', {
      event_id: eventId,
      ticket_count: ticketCount,
    })
    return data
  }

  return {
    events, currentEvent, categories, totalPages, total, loading,
    fetchEvents, fetchEvent, fetchCategories, createEvent, updateEvent,
    deleteEvent, registerForEvent,
  }
})

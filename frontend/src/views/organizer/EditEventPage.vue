<script setup>
defineProps({ id: String })
</script>
<template>
  <div class="max-w-3xl mx-auto px-4 py-8">
    <h1 class="font-display text-3xl font-bold mb-6">Edit Event</h1>
    <p class="text-gray-500">Event ID: {{ id }}</p>
    <div class="bg-yellow-50 border border-yellow-200 rounded-lg p-4 mt-4 text-sm text-yellow-800">
      TODO: Implement edit form — reuse CreateEventPage form with pre-filled data from GET /api/events/:id.
    </div>
  </div>
</template>

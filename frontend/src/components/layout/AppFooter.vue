<template>
  <footer class="bg-gray-900 text-gray-400 mt-auto">
    <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
      <div class="grid grid-cols-1 md:grid-cols-4 gap-8">
        <div>
          <div class="flex items-center gap-2 mb-4">
            <span class="text-2xl">🎫</span>
            <span class="font-display font-bold text-lg text-white">EventNest</span>
          </div>
          <p class="text-sm leading-relaxed">
            Discover amazing events near you or create your own. Connect with your community through unforgettable experiences.
          </p>
        </div>
        <div>
          <h4 class="text-white text-sm font-semibold mb-3">Discover</h4>
          <ul class="space-y-2 text-sm">
            <li><RouterLink to="/events" class="hover:text-white transition-colors">All Events</RouterLink></li>
            <li><RouterLink to="/events?category=technology" class="hover:text-white transition-colors">Technology</RouterLink></li>
            <li><RouterLink to="/events?category=music" class="hover:text-white transition-colors">Music</RouterLink></li>
            <li><RouterLink to="/events?category=business" class="hover:text-white transition-colors">Business</RouterLink></li>
          </ul>
        </div>
        <div>
          <h4 class="text-white text-sm font-semibold mb-3">Organize</h4>
          <ul class="space-y-2 text-sm">
            <li><RouterLink to="/organizer/events/create" class="hover:text-white transition-colors">Create Event</RouterLink></li>
            <li><RouterLink to="/organizer/events" class="hover:text-white transition-colors">Manage Events</RouterLink></li>
          </ul>
        </div>
        <div>
          <h4 class="text-white text-sm font-semibold mb-3">Account</h4>
          <ul class="space-y-2 text-sm">
            <li><RouterLink to="/login" class="hover:text-white transition-colors">Log In</RouterLink></li>
            <li><RouterLink to="/signup" class="hover:text-white transition-colors">Sign Up</RouterLink></li>
            <li><RouterLink to="/my-tickets" class="hover:text-white transition-colors">My Tickets</RouterLink></li>
          </ul>
        </div>
      </div>
      <div class="border-t border-gray-800 mt-10 pt-6 text-center text-xs">
        <p>&copy; 2026 EventNest — CMPE 202 Team Project. Built with Vue.js, Flask, and PostgreSQL.</p>
      </div>
    </div>
  </footer>
</template>
